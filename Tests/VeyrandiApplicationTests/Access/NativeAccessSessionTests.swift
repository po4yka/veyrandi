import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@MainActor
@Suite("Purchase access session")
struct NativeAccessSessionTests {
    private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private static let id = "test.product"
    private let offer = NativeAccessOffer(
        id: Self.id, name: "Test", displayPrice: "$1.00", period: nil, renews: false, trial: nil,
        isFamilyShareable: false)

    private func session(_ store: FakeAccessStore, catalog: [String] = [Self.id]) -> NativeAccessSession {
        NativeAccessSession(
            store: store, catalog: .init(productIDs: catalog), owner: .init(), now: { [now] in now })
    }

    private func transaction(_ verification: NativeAccessTransaction.Verification) -> NativeAccessTransaction {
        NativeAccessTransaction(
            productID: Self.id, verification: verification, ownership: .purchased,
            purchasedAt: now.addingTimeInterval(-60))
    }

    @Test("The release catalog offers nothing and asks the Store nothing")
    func releaseCatalog() async {
        #expect(NativeAccessCatalog.release.productIDs.isEmpty)
        let store = FakeAccessStore()
        let session = session(store, catalog: [])
        await session.reload()
        #expect(session.phase == .ready)
        #expect(!session.isOffered)
        #expect(await store.reads == 0)
    }

    @Test("A verified purchase grants its product and no other")
    func verified() async {
        let store = FakeAccessStore(offers: [offer])
        let verified = transaction(.verified)
        await store.set(purchase: .success(.completed(verified)), onPurchase: [verified])
        let session = session(store)
        await session.reload()
        #expect(!session.isGranted(productID: Self.id))
        await session.purchase(offer)
        #expect(session.outcome == .purchased)
        #expect(session.isGranted(productID: Self.id))
        #expect(!session.isGranted(productID: "test.other"))
    }

    @Test(
        "Unverified, pending, cancelled and failed purchases grant nothing",
        arguments: [
            (FakeAccessStore.Purchase.success(.pending), NativeAccessSession.Outcome?.some(.pending)),
            (.success(.cancelled), nil),
            (.failure, .some(.notConfirmed)),
        ])
    func noGrant(result: FakeAccessStore.Purchase, expected: NativeAccessSession.Outcome?) async {
        let store = FakeAccessStore(offers: [offer])
        await store.set(purchase: result, onPurchase: [])
        let session = session(store)
        await session.purchase(offer)
        #expect(session.outcome == expected)
        #expect(!session.isGranted(productID: Self.id))
    }

    @Test("An unverified purchase says so and grants nothing")
    func unverified() async {
        let store = FakeAccessStore(offers: [offer])
        let unverified = transaction(.unverified)
        await store.set(purchase: .success(.completed(unverified)), onPurchase: [unverified])
        let session = session(store)
        await session.purchase(offer)
        #expect(session.outcome == .notVerified)
        #expect(!session.isGranted(productID: Self.id))
    }

    @Test("Restore reports a found right, nothing found and a failure")
    func restore() async {
        let store = FakeAccessStore(offers: [offer])
        let session = session(store)
        await session.restore()
        #expect(session.outcome == .nothingToRestore)
        await store.set(transactions: [transaction(.verified)])
        await session.restore()
        #expect(session.outcome == .restored)
        #expect(session.isGranted(productID: Self.id))
        await store.set(restoreFails: true)
        await session.restore()
        #expect(session.outcome == .restoreFailed)
        #expect(session.isGranted(productID: Self.id))
        await store.set(restoreFails: false)
        await store.set(transactionsFail: true)
        await session.restore()
        #expect(session.outcome == .restoreFailed)
    }

    @Test("A failed read keeps known rights and an empty session shows unavailable")
    func readFailure() async {
        let store = FakeAccessStore(offers: [offer], transactions: [transaction(.verified)])
        await store.set(readFails: true)
        let empty = session(store)
        await empty.reload()
        #expect(empty.phase == .unavailable)
        await store.set(readFails: false)
        let session = session(store)
        await session.reload()
        await store.set(readFails: true)
        await session.reload()
        #expect(session.phase == .ready)
        #expect(session.isGranted(productID: Self.id))
    }

    @Test("A failed offer read still updates rights, and a failed rights read keeps them")
    func partialRead() async {
        let store = FakeAccessStore(offers: [offer], transactions: [transaction(.verified)])
        await store.set(offersFail: true)
        let session = session(store)
        await session.reload()
        #expect(session.isGranted(productID: Self.id))
        #expect(session.phase == .unavailable)
        await store.set(offersFail: false)
        await store.set(transactionsFail: true)
        await session.reload()
        #expect(session.isGranted(productID: Self.id))
        #expect(session.offers == [offer])
        #expect(session.phase == .ready)
    }

    @Test("A read that finishes after a later one cannot bring back a refunded right")
    func readOrder() async {
        let store = FakeAccessStore(offers: [offer], transactions: [transaction(.verified)])
        let session = session(store)
        await store.holdNextTransactionRead()
        let older = Task { await session.reload() }
        await eventually { await store.heldReads == 1 }
        await store.set(transactions: [])
        await session.reload()
        #expect(!session.isGranted(productID: Self.id))
        await store.releaseHeldRead()
        await older.value
        #expect(!session.isGranted(productID: Self.id))
    }

    @Test("A cancelled read reports no unavailable Store")
    func cancelledRead() async {
        let session = session(FakeAccessStore(offers: [offer]))
        let reload = Task { await session.reload() }
        reload.cancel()
        await reload.value
        #expect(session.phase == .loading)
    }

    @Test("A change during the first read is not lost")
    func changeDuringFirstRead() async {
        let store = FakeAccessStore(offers: [offer])
        await store.changeDuringNextTransactionRead(to: [transaction(.verified)])
        let session = session(store)
        let running = Task { await session.run() }
        await eventually { session.isGranted(productID: Self.id) }
        running.cancel()
        await running.value
        #expect(session.isGranted(productID: Self.id))
    }

    @Test("A later Store change grants the right and clears the old purchase result")
    func laterChange() async {
        let store = FakeAccessStore(offers: [offer])
        await store.set(purchase: .success(.pending), onPurchase: [])
        let session = session(store)
        let running = Task { await session.run() }
        await eventually { await store.subscribers == 1 && session.phase == .ready }
        await session.purchase(offer)
        #expect(session.outcome == .pending)
        await store.set(transactions: [transaction(.verified)])
        store.signalChange()
        await eventually { session.isGranted(productID: Self.id) }
        running.cancel()
        await running.value
        #expect(session.isGranted(productID: Self.id))
        #expect(session.outcome == nil)
    }

    private func eventually(_ condition: () async -> Bool) async {
        for _ in 0..<400 {
            if await condition() { return }
            try? await Task.sleep(for: .milliseconds(5))
        }
    }
}

actor FakeAccessStore: NativeAccessStore {
    enum Purchase: Sendable { case success(NativeAccessPurchaseOutcome), failure }

    /// Keeps a stream for each subscriber and drops a signal with no subscriber, as `Transaction.updates` does.
    private final class Changes: @unchecked Sendable {
        private let lock = NSLock()
        private var continuations: [AsyncStream<Void>.Continuation] = []
        var count: Int { lock.withLock { continuations.count } }
        func stream() -> AsyncStream<Void> {
            let (stream, continuation) = AsyncStream<Void>.makeStream()
            lock.withLock { continuations.append(continuation) }
            return stream
        }
        func signal() { lock.withLock { continuations.forEach { $0.yield() } } }
    }

    private var storedOffers: [NativeAccessOffer]
    private var stored: [NativeAccessTransaction]
    private var purchaseResult = Purchase.success(.cancelled)
    private var afterPurchase: [NativeAccessTransaction] = []
    private var restoreFails = false
    private var offersFail = false
    private var transactionsFail = false
    private var holdsNextRead = false
    private var held: CheckedContinuation<Void, Never>?
    private var changeDuringRead: [NativeAccessTransaction]?
    private(set) var reads = 0
    private(set) var heldReads = 0
    private nonisolated let hub = Changes()
    var subscribers: Int { hub.count }

    init(offers: [NativeAccessOffer] = [], transactions: [NativeAccessTransaction] = []) {
        storedOffers = offers
        stored = transactions
    }

    func set(purchase: Purchase, onPurchase: [NativeAccessTransaction]) {
        purchaseResult = purchase
        afterPurchase = onPurchase
    }
    func set(transactions: [NativeAccessTransaction]) { stored = transactions }
    func set(restoreFails: Bool) { self.restoreFails = restoreFails }
    func set(offersFail: Bool) { self.offersFail = offersFail }
    func set(transactionsFail: Bool) { self.transactionsFail = transactionsFail }
    func set(readFails: Bool) {
        offersFail = readFails
        transactionsFail = readFails
    }
    func holdNextTransactionRead() { holdsNextRead = true }
    func releaseHeldRead() {
        held?.resume()
        held = nil
    }
    func changeDuringNextTransactionRead(to transactions: [NativeAccessTransaction]) {
        changeDuringRead = transactions
    }
    nonisolated func signalChange() { hub.signal() }

    func offers(productIDs: [String]) async throws -> [NativeAccessOffer] {
        reads += 1
        try Task.checkCancellation()
        if offersFail { throw DomainValidationError.invalidState("controlled read") }
        return storedOffers
    }
    func transactions(productIDs: [String]) async throws -> [NativeAccessTransaction] {
        try Task.checkCancellation()
        if transactionsFail { throw DomainValidationError.invalidState("controlled read") }
        let snapshot = stored
        if let changed = changeDuringRead {
            changeDuringRead = nil
            stored = changed
            hub.signal()
        }
        if holdsNextRead {
            holdsNextRead = false
            heldReads += 1
            await withCheckedContinuation { held = $0 }
        }
        return snapshot
    }
    func purchase(productID: String) async throws -> NativeAccessPurchaseOutcome {
        switch purchaseResult {
        case .failure: throw DomainValidationError.invalidState("controlled purchase")
        case .success(let outcome):
            stored += afterPurchase
            return outcome
        }
    }
    func restore() async throws {
        if restoreFails { throw DomainValidationError.invalidState("controlled restore") }
    }
    nonisolated func changes() -> AsyncStream<Void> { hub.stream() }
}
