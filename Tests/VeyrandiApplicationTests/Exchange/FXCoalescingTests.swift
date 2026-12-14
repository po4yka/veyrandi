import Foundation
import Testing
@testable import VeyrandiApplication
import VeyrandiCore

let fxEventDeadline: Duration = .seconds(30)

func fxPollPause() async { try? await Task.sleep(for: .milliseconds(1)) }

actor GatedProvider: FXRateProvider {
    nonisolated let source: FXSource
    private let table: FXTable
    private var calls = 0
    private var isOpen = false
    private var cancelled = false
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private var callWatchers: [(count: Int, continuation: AsyncStream<Void>.Continuation)] = []
    private var cancellationWatchers: [AsyncStream<Void>.Continuation] = []

    init(source: FXSource = .nbg, table: FXTable) {
        self.source = source
        self.table = table
    }

    func fetch(_ query: FXQuery) async throws -> FXTable {
        calls += 1
        let reached = callWatchers.filter { $0.count <= calls }
        callWatchers.removeAll { $0.count <= calls }
        for watcher in reached { watcher.continuation.finish() }
        if !isOpen {
            await withTaskCancellationHandler {
                await withCheckedContinuation { waiters.append($0) }
            } onCancel: {
                Task { await self.markCancelled() }
            }
        }
        try Task.checkCancellation()
        return table
    }

    func open() {
        isOpen = true
        let pending = waiters
        waiters = []
        for waiter in pending { waiter.resume() }
    }

    private func markCancelled() {
        cancelled = true
        let pending = cancellationWatchers
        cancellationWatchers = []
        for watcher in pending { watcher.finish() }
        open()
    }

    var callCount: Int { calls }
    var sawCancellation: Bool { cancelled }

    func waitForCalls(_ count: Int) async -> Int {
        if calls < count {
            let (reached, continuation) = AsyncStream<Void>.makeStream()
            callWatchers.append((count, continuation))
            for await _ in reached {}
        }
        return calls
    }

    func waitForCancellation() async -> Bool {
        if !cancelled {
            let (reached, continuation) = AsyncStream<Void>.makeStream()
            cancellationWatchers.append(continuation)
            for await _ in reached {}
        }
        return cancelled
    }
}

@Suite(.timeLimit(.minutes(1)))
struct FXCoalescingTests {
    func waitForWaiters(
        _ service: FXRateService, _ query: FXQuery, count: Int, deadline: Duration = fxEventDeadline
    ) async -> Int {
        let end = ContinuousClock.now.advanced(by: deadline)
        while await service.waiterCount(for: query) < count, ContinuousClock.now < end { await fxPollPause() }
        return await service.waiterCount(for: query)
    }

    func service(_ provider: GatedProvider) throws -> FXRateService {
        try FXRateService(providers: [provider], cache: FXMemoryCache(), enabledSources: [provider.source])
    }

    @Test func identicalConcurrentReadsFetchOnce() async throws {
        let provider = GatedProvider(table: try FXCacheTests.table(retrievedAt: 5))
        let service = try service(provider)
        let query = try FXCacheTests.query()
        let day = try FXCacheTests.day()
        async let first = service.read(query, asOf: day, policy: FXReadPolicy())
        #expect(await provider.waitForCalls(1) == 1)
        async let second = service.read(query, asOf: day, policy: FXReadPolicy())
        #expect(await waitForWaiters(service, query, count: 2) == 2)
        await provider.open()
        let (one, two) = try await (first, second)
        #expect(one.origin == .network && two.origin == .network)
        #expect(one.table == two.table)
        #expect(await provider.callCount == 1)
    }

    @Test func readsThatDifferOnlyInCurrenciesShareOneFetchAndKeepTheirOwnCoverage() async throws {
        let provider = GatedProvider(table: try FXCacheTests.table(retrievedAt: 5))
        let service = try service(provider)
        let day = try FXCacheTests.day()
        let narrow = try FXCacheTests.query(["USD", "GEL"])
        let wide = try FXCacheTests.query(["USD", "GEL", "EUR"])
        async let first = service.read(narrow, asOf: day, policy: FXReadPolicy())
        #expect(await provider.waitForCalls(1) == 1)
        async let second = service.read(wide, asOf: day, policy: FXReadPolicy())
        #expect(await waitForWaiters(service, narrow, count: 2) == 2)
        await provider.open()
        let (one, two) = try await (first, second)
        #expect(one.missingCurrencies.isEmpty)
        #expect(two.missingCurrencies == ["EUR"])
        #expect(await provider.callCount == 1)
    }

    @Test func differentVariantsFetchSeparately() async throws {
        let day = try FXCacheTests.day()
        let row = FXObservation(
            source: .frankfurter,
            quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal("2.6")),
            evidence: try FXEvidence(provider: "ECB", referenceDate: day, kind: .officialReference))
        let table = try FXTable(source: .frankfurter, observations: [row], retrievedAt: Date(timeIntervalSince1970: 5))
        let provider = GatedProvider(source: .frankfurter, table: table)
        let service = try service(provider)
        let blended = try FXQuery(source: .frankfurter, currencies: ["USD", "GEL"])
        let ecb = try FXQuery(source: .frankfurter, currencies: ["USD", "GEL"], variant: .provider("ECB"))
        async let first = service.read(blended, asOf: day, policy: FXReadPolicy())
        async let second = service.read(ecb, asOf: day, policy: FXReadPolicy())
        #expect(await provider.waitForCalls(2) == 2)
        await provider.open()
        _ = try await (first, second)
        #expect(await provider.callCount == 2)
    }

    @Test func cancellingOneWaiterReturnsPromptlyAndLeavesTheOtherResultIntact() async throws {
        let provider = GatedProvider(table: try FXCacheTests.table(retrievedAt: 5))
        let service = try service(provider)
        let query = try FXCacheTests.query()
        let day = try FXCacheTests.day()
        let first = Task { try await service.read(query, asOf: day, policy: FXReadPolicy()) }
        #expect(await provider.waitForCalls(1) == 1)
        let second = Task { try await service.read(query, asOf: day, policy: FXReadPolicy()) }
        #expect(await waitForWaiters(service, query, count: 2) == 2)
        let (finished, done) = AsyncStream<Void>.makeStream()
        let watcher = Task {
            _ = await first.result
            done.finish()
        }
        first.cancel()
        for await _ in finished {}
        #expect(await waitForWaiters(service, query, count: 1) == 1)
        #expect(await provider.sawCancellation == false)
        await provider.open()
        await watcher.value
        await #expect(throws: CancellationError.self) { try await first.value }
        let read = try await second.value
        #expect(read.origin == .network)
        #expect(read.table.observations.count == 1)
        #expect(await provider.callCount == 1)
    }

    @Test func cancellingEveryWaiterCancelsTheProviderFetch() async throws {
        let provider = GatedProvider(table: try FXCacheTests.table(retrievedAt: 5))
        let service = try service(provider)
        let query = try FXCacheTests.query()
        let day = try FXCacheTests.day()
        let first = Task { try await service.read(query, asOf: day, policy: FXReadPolicy()) }
        #expect(await provider.waitForCalls(1) == 1)
        let second = Task { try await service.read(query, asOf: day, policy: FXReadPolicy()) }
        #expect(await waitForWaiters(service, query, count: 2) == 2)
        first.cancel()
        second.cancel()
        #expect(await provider.waitForCancellation())
        await #expect(throws: CancellationError.self) { try await first.value }
        await #expect(throws: CancellationError.self) { try await second.value }
        #expect(await provider.callCount == 1)
    }

    @Test func aReadAfterCompletionFetchesAgain() async throws {
        let provider = GatedProvider(table: try FXCacheTests.table(retrievedAt: 5))
        await provider.open()
        let service = try service(provider)
        let query = try FXCacheTests.query()
        let day = try FXCacheTests.day()
        _ = try await service.read(query, asOf: day, policy: FXReadPolicy())
        _ = try await service.read(query, asOf: day, policy: FXReadPolicy())
        #expect(await provider.callCount == 2)
    }
}
