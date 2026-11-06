import Foundation
import Testing
@testable import VeyrandiApplication
import VeyrandiCore

/// A missing event fails after this time. A wait ends as soon as its event arrives, so only a defect pays this cost,
/// and a loaded machine does not fail a test.
let fxEventDeadline: Duration = .seconds(30)

/// Sleeps between polls. A sleep frees the worker thread for the task that the poll waits for.
func fxPollPause() async { try? await Task.sleep(for: .milliseconds(1)) }

/// A provider whose fetch waits until the test opens the gate. It counts calls and observes cancellation.
actor GatedProvider: FXRateProvider {
    nonisolated let source: FXSource
    private let table: FXTable
    private var calls = 0
    private var isOpen = false
    private var cancelled = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    init(source: FXSource = .nbg, table: FXTable) {
        self.source = source
        self.table = table
    }

    func fetch(_ query: FXQuery) async throws -> FXTable {
        calls += 1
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
        open()
    }

    var callCount: Int { calls }
    var sawCancellation: Bool { cancelled }

    /// Waits until the provider has `count` calls, or the deadline passes. Returns the observed count.
    func waitForCalls(_ count: Int, deadline: Duration = fxEventDeadline) async -> Int {
        let end = ContinuousClock.now.advanced(by: deadline)
        while calls < count, ContinuousClock.now < end { await fxPollPause() }
        return calls
    }

    func waitForCancellation(deadline: Duration = fxEventDeadline) async -> Bool {
        let end = ContinuousClock.now.advanced(by: deadline)
        while !cancelled, ContinuousClock.now < end { await fxPollPause() }
        return cancelled
    }
}

/// A one-shot signal that a test polls with a deadline, so a missing event fails the test instead of hanging it.
actor Signal {
    private var raised = false
    func raise() { raised = true }
    func wait(deadline: Duration = fxEventDeadline) async -> Bool {
        let end = ContinuousClock.now.advanced(by: deadline)
        while !raised, ContinuousClock.now < end { await fxPollPause() }
        return raised
    }
}

struct FXCoalescingTests {
    /// Waits until `count` readers wait on the shared fetch for `query`. The deadline is only a backstop.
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
        let finished = Signal()
        let watcher = Task {
            _ = await first.result
            await finished.raise()
        }
        first.cancel()
        // The gate is still closed: the cancelled reader must not wait for the shared fetch.
        #expect(await finished.wait())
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
