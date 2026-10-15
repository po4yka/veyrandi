import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorAuthorizationReplayTests {
    @Test func concurrentIdenticalAuthorizationCallsDispatchOnceAndShareOriginalReceipt() async throws {
        let run = try await ConcurrentAuthorizationRun()
        defer { run.disk.dispose() }
        let first = run.start()
        await run.adapter.waitForRequest()
        let second = run.start()
        // Each caller has independently read the actual authorizing connection under the real store's basis gate.
        await run.store.waitForConnections(2)
        await run.adapter.release()
        let firstResult = await first.result, secondResult = await second.result
        #expect(await run.adapter.calls == 1)
        let accepted = try firstResult.get()
        #expect(try secondResult.get() == accepted)
        #expect(accepted.original.operationID == run.operation)
        #expect(try await run.disk.store.receipts(expectedBasis: run.disk.source.basis) == [run.pending, accepted])
        #expect(
            try await run.disk.reopen().lookup(operationID: run.operation, expectedBasis: run.disk.source.basis)
                == accepted)
        #expect(try await run.disk.ledger.read(spaceID: run.disk.base.space) == run.disk.source)
    }
    @Test func unknownAuthorizationAndBindingRetryUseOriginalReceiptsWithoutAnotherAdapterCall() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let adapter = try CountingConnectorAdapter()
        let registry = try NativeConnectorRegistry(adapters: [adapter])
        let initialHost = NativeConnectorHost(registry: registry, store: fixture.store)
        let pending = try await fixture.prepare(host: initialHost)
        let operation = UUID()
        let failingStore = try fixture.reopen(observer: { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw ConnectorTestError.acknowledgement }
        })
        let failingHost = NativeConnectorHost(registry: registry, store: failingStore)
        let callback = NativeSourceAuthorizationCallback(
            attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback)
        await #expect(throws: ConnectorTestError.acknowledgement) {
            try await failingHost.finishAuthorization(
                pending: pending, callback: callback, operationID: operation)
        }
        let sameHostReceipt = try await failingHost.finishAuthorization(
            pending: pending, callback: callback, operationID: operation)
        let reopenedHost = NativeConnectorHost(registry: registry, store: try fixture.reopen())
        let accepted = try await reopenedHost.finishAuthorization(
            pending: pending, callback: callback, operationID: operation)
        #expect(await adapter.calls == 1)
        #expect(sameHostReceipt == accepted)
        let bindingOperation = UUID()
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.base.space, id: fixture.base.sourceUnit.id)
        await #expect(throws: ConnectorTestError.acknowledgement) {
            try await failingHost.bind(
                authorized: accepted, choice: .init(externalAccountID: "external-one", unit: unit),
                source: fixture.source, operationID: bindingOperation)
        }
        let bound = try await reopenedHost.bind(
            authorized: accepted, choice: .init(externalAccountID: "external-one", unit: unit),
            source: fixture.source, operationID: bindingOperation)
        #expect(bound.connection.bindings.count == 1)
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis) == [bound.connection])
        #expect(try await fixture.ledger.read(spaceID: fixture.base.space) == fixture.source)
    }
}
actor CountingConnectorAdapter: NativeSourceAdapter {
    nonisolated let manifest: NativeConnectorManifest
    private(set) var calls = 0
    init() throws { manifest = try ConnectorTestAdapter(id: "one").manifest }
    func authorizeRead(
        request: NativeConnectorMutation, callback: NativeSourceAuthorizationCallback
    ) async throws -> NativeSourceAuthorizationResult {
        calls += 1
        return try await ConnectorTestAdapter(id: "one").authorizeRead(request: request, callback: callback)
    }
}

extension NativeConnectorAuthorizationReplayTests {
    @Test(arguments: ["callback", "completion", "pending"])
    func conflictingInFlightRequestCannotJoinOrDispatch(kind: String) async throws {
        let run = try await ConcurrentAuthorizationRun(rejectDuplicateDispatch: true)
        defer { run.disk.dispose() }
        let other = try await run.disk.prepare(host: run.host)
        let owner = run.start()
        await run.adapter.waitForRequest()
        let pending = kind == "pending" ? other : run.pending
        let callback = NativeSourceAuthorizationCallback(
            attemptID: kind == "callback" ? UUID() : pending.connection.attemptID,
            callbackURL: run.adapter.manifest.callback)
        await #expect(throws: DomainValidationError.conflict) {
            try await run.host.finishAuthorization(
                pending: pending, callback: callback, operationID: kind == "completion" ? UUID() : run.operation)
        }
        #expect(await run.adapter.calls == 1)
        await run.adapter.release()
        let accepted = try await owner.value
        #expect(accepted.original.operationID == run.operation)
        #expect(try await run.disk.store.connections(expectedBasis: run.disk.source.basis).contains(other.connection))
    }

    @Test func cancelledDuplicateDuringAuthorityReadDoesNotCancelOwnerOrReceiveReceipt() async throws {
        let run = try await ConcurrentAuthorizationRun(rejectDuplicateDispatch: true, pauseSecondRead: true)
        defer { run.disk.dispose() }
        let owner = run.start()
        await run.adapter.waitForRequest()
        let duplicate = run.start()
        await run.store.waitForConnections(2)
        duplicate.cancel()
        await run.store.releaseRead()
        let duplicateResult = await duplicate.result
        #expect(throws: CancellationError.self) { try duplicateResult.get() }
        #expect(await run.adapter.calls == 1)
        await run.adapter.release()
        let accepted = try await owner.value
        #expect(try await run.disk.store.receipts(expectedBasis: run.disk.source.basis) == [run.pending, accepted])
    }

    @Test func ownerResultSurvivesCompletionWhileDuplicateAuthorityReadIsPaused() async throws {
        let run = try await ConcurrentAuthorizationRun(pauseSecondRead: true)
        defer { run.disk.dispose() }
        let owner = run.start()
        await run.adapter.waitForRequest()
        let duplicate = run.start()
        await run.store.waitForConnections(2)
        await run.adapter.release()
        let accepted = try await owner.value
        // The initiating call and its transient host-map ownership have ended before the duplicate resumes.
        await run.store.releaseRead()
        #expect(try await duplicate.value == accepted)
        #expect(await run.adapter.calls == 1)
        #expect(try await run.disk.store.receipts(expectedBasis: run.disk.source.basis) == [run.pending, accepted])
    }

    @Test func cancelledOwnerRejectsCompletionAndClearsFlightForExplicitOriginalRetry() async throws {
        let run = try await ConcurrentAuthorizationRun()
        defer { run.disk.dispose() }
        let owner = run.start()
        await run.adapter.waitForRequest()
        let duplicate = run.start()
        await run.store.waitForConnections(2)
        owner.cancel()
        await run.adapter.release()
        let ownerResult = await owner.result, duplicateResult = await duplicate.result
        #expect(throws: CancellationError.self) { try ownerResult.get() }
        #expect(throws: CancellationError.self) { try duplicateResult.get() }
        #expect(try await run.disk.store.receipts(expectedBasis: run.disk.source.basis) == [run.pending])
        let retried = try await run.start().value
        #expect(retried.original.operationID == run.operation)
        #expect(await run.adapter.calls == 2)
        #expect(try await run.disk.store.receipts(expectedBasis: run.disk.source.basis) == [run.pending, retried])
    }

    @Test func failedOwnerReleasesWaitersAndClearsFlightWithoutLosingOriginal() async throws {
        let run = try await ConcurrentAuthorizationRun()
        defer { run.disk.dispose() }
        let owner = run.start()
        await run.adapter.waitForRequest()
        let duplicate = run.start()
        await run.store.waitForConnections(2)
        await run.adapter.release(failing: true)
        let ownerResult = await owner.result, duplicateResult = await duplicate.result
        #expect(throws: ConcurrentAuthorizationError.failedResponse) { try ownerResult.get() }
        #expect(throws: ConcurrentAuthorizationError.failedResponse) { try duplicateResult.get() }
        #expect(try await run.disk.store.receipts(expectedBasis: run.disk.source.basis) == [run.pending])
        await run.adapter.release()
        let accepted = try await run.start().value
        #expect(accepted.original.operationID == run.operation)
        #expect(await run.adapter.calls == 2)
    }
}

extension NativeConnectorAuthorizationReplayTests {
    @Test func joinedCallerMustPassActualCurrentAuthorityBeforeReceivingOwnerResult() async throws {
        let run = try await ConcurrentAuthorizationRun()
        defer { run.disk.dispose() }
        let owner = run.start()
        await run.adapter.waitForRequest()
        let current = try await run.disk.ledger.commit(
            run.disk.base.command(
                "unrelated account", [.account(run.disk.base.destination), .unit(run.disk.base.destinationUnit)]),
            expectedBasis: run.disk.source.basis, at: run.disk.base.instant
        ).read
        await #expect(throws: DomainValidationError.conflict) {
            try await run.host.finishAuthorization(
                pending: run.pending, callback: run.callback, operationID: run.operation)
        }
        await run.adapter.release()
        let result = await owner.result
        #expect(throws: DomainValidationError.conflict) { try result.get() }
        #expect(await run.adapter.calls == 1)
        #expect(try await run.disk.store.receipts(expectedBasis: current.basis) == [run.pending])
        #expect(try await run.disk.ledger.read(spaceID: run.disk.base.space) == current)
    }

    @Test func joinedAuthorizationDoesNotBlockExplicitLocalCancellation() async throws {
        let run = try await ConcurrentAuthorizationRun()
        defer { run.disk.dispose() }
        let owner = run.start()
        await run.adapter.waitForRequest()
        let duplicate = run.start()
        await run.store.waitForConnections(2)
        let cancelled = try await run.host.cancel(pending: run.pending, source: run.disk.source, operationID: UUID())
        await run.adapter.release()
        let ownerResult = await owner.result, duplicateResult = await duplicate.result
        #expect(throws: DomainValidationError.conflict) { try ownerResult.get() }
        #expect(throws: DomainValidationError.conflict) { try duplicateResult.get() }
        #expect(await run.adapter.calls == 1)
        #expect(try await run.disk.store.connections(expectedBasis: run.disk.source.basis) == [cancelled.connection])
        #expect(try await run.disk.store.receipts(expectedBasis: run.disk.source.basis) == [run.pending, cancelled])
    }
}

private struct ConcurrentAuthorizationRun {
    let disk: ConnectorFixture
    let adapter: ConcurrentCompletionAdapter
    let store: ConnectorAdmissionStore
    let host: NativeConnectorHost
    let pending: NativeConnectorReceipt
    let callback: NativeSourceAuthorizationCallback
    let operation = UUID()
    init(rejectDuplicateDispatch: Bool = false, pauseSecondRead: Bool = false) async throws {
        disk = try await ConnectorFixture()
        adapter = try ConcurrentCompletionAdapter(rejectDuplicateDispatch: rejectDuplicateDispatch)
        store = ConnectorAdmissionStore(base: disk.store, pauseSecondRead: pauseSecondRead)
        host = NativeConnectorHost(registry: try .init(adapters: [adapter]), store: store)
        pending = try await disk.prepare(host: host)
        callback = .init(attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback)
    }
    func start() -> Task<NativeConnectorReceipt, any Error> {
        let host = host, pending = pending, callback = callback, operation = operation
        return Task { try await host.finishAuthorization(pending: pending, callback: callback, operationID: operation) }
    }
}

private enum ConcurrentAuthorizationError: Error, Equatable { case duplicateDispatch, failedResponse }

private actor ConcurrentCompletionAdapter: NativeSourceAdapter {
    nonisolated let manifest: NativeConnectorManifest
    private(set) var calls = 0
    private let rejectDuplicateDispatch: Bool
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private var observer: CheckedContinuation<Void, Never>?
    private var released = false
    private var failing = false
    init(rejectDuplicateDispatch: Bool = false) throws {
        manifest = try ConnectorTestAdapter(id: "one").manifest
        self.rejectDuplicateDispatch = rejectDuplicateDispatch
    }
    func authorizeRead(
        request: NativeConnectorMutation, callback: NativeSourceAuthorizationCallback
    ) async throws -> NativeSourceAuthorizationResult {
        calls += 1
        if rejectDuplicateDispatch && calls > 1 { throw ConcurrentAuthorizationError.duplicateDispatch }
        observer?.resume(); observer = nil
        if !released { await withCheckedContinuation { waiters.append($0) } }
        try Task.checkCancellation()
        if failing { throw ConcurrentAuthorizationError.failedResponse }
        return try await ConnectorTestAdapter(id: "one").authorizeRead(request: request, callback: callback)
    }
    func waitForRequest() async {
        if calls > 0 { return }
        await withCheckedContinuation { observer = $0 }
    }
    func release(failing: Bool = false) {
        released = true; self.failing = failing
        let pending = waiters; waiters.removeAll()
        for waiter in pending { waiter.resume() }
    }
}

/// Reads remain the real store's checked current authority. Only admission suspension is controlled here.
private actor ConnectorAdmissionStore: NativeConnectorStore {
    let base: any NativeConnectorStore
    private let pauseSecondRead: Bool
    private var reads = 0
    private var readers: [(Int, CheckedContinuation<Void, Never>)] = []
    private var paused: CheckedContinuation<Void, Never>?
    init(base: any NativeConnectorStore, pauseSecondRead: Bool) {
        self.base = base; self.pauseSecondRead = pauseSecondRead
    }
    func connections(expectedBasis: CalculationReadBasis) async throws -> [NativeConnectorConnection] {
        let value = try await base.connections(expectedBasis: expectedBasis)
        reads += 1
        let completed = readers.filter { $0.0 <= reads }; readers.removeAll { $0.0 <= reads }
        for (_, observer) in completed { observer.resume() }
        if reads == 2 && pauseSecondRead { await withCheckedContinuation { paused = $0 } }
        return value
    }
    func waitForConnections(_ count: Int) async {
        if reads >= count { return }
        await withCheckedContinuation { readers.append((count, $0)) }
    }
    func releaseRead() { paused?.resume(); paused = nil }
    func receipts(expectedBasis: CalculationReadBasis) async throws -> [NativeConnectorReceipt] {
        try await base.receipts(expectedBasis: expectedBasis)
    }
    func lookup(operationID: UUID, expectedBasis: CalculationReadBasis) async throws -> NativeConnectorReceipt? {
        try await base.lookup(operationID: operationID, expectedBasis: expectedBasis)
    }
    func accept(_ mutation: NativeConnectorMutation) async throws -> NativeConnectorReceipt {
        try await base.accept(mutation)
    }
    func provenance(expectedBasis: CalculationReadBasis) async throws -> NativeConnectorProvenance {
        try await base.provenance(expectedBasis: expectedBasis)
    }
}
