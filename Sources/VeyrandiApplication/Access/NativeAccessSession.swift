public import Foundation
public import Observation
public import VeyrandiCore

/// The state of the Purchases and access page. It reads rights from the Store each time and stores none, so a backup,
/// a restored book or a changed membership cannot carry a purchase right.
@MainActor
@Observable
public final class NativeAccessSession {
    public enum Phase: Hashable, Sendable { case loading, ready, unavailable }

    public enum Outcome: Hashable, Sendable {
        case purchased, pending, notVerified, notConfirmed, restored, nothingToRestore, restoreFailed
    }

    public private(set) var phase = Phase.loading
    public private(set) var offers: [NativeAccessOffer] = []
    public private(set) var access: [NativeProductAccess] = []
    public private(set) var outcome: Outcome?
    public private(set) var isBusy = false

    public var isOffered: Bool { !catalog.productIDs.isEmpty }

    private let store: any NativeAccessStore
    private let catalog: NativeAccessCatalog
    private let owner: EntityID<LocalIdentity>
    private let now: @Sendable () -> Date
    private var startedRead = 0
    private var appliedRead = 0

    public init(
        store: any NativeAccessStore, catalog: NativeAccessCatalog, owner: EntityID<LocalIdentity>,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.store = store
        self.catalog = catalog
        self.owner = owner
        self.now = now
    }

    /// The only question a future feature gate asks. A product that the Store did not verify as current answers no.
    public func isGranted(productID: String) -> Bool {
        access.contains { $0.id == productID && $0.isGranted(at: now()) }
    }

    /// Follows the Store for the life of the caller's task, so that a renewal or a refund also arrives with no open
    /// page. It subscribes before the first read, so a change during that read is not lost.
    public func run() async {
        let changes = store.changes()
        await reload()
        for await _ in changes {
            if !isBusy { outcome = nil }
            await reload()
        }
    }

    public func reload() async {
        _ = await read()
    }

    /// Reads offers and rights apart, because a closed storefront says nothing about a right. A failed read keeps the
    /// last known value: a network problem is not an expiry. A read that finishes after a later one changes nothing.
    /// Returns the rights that this read found, or nil if it found none.
    private func read() async -> [NativeProductAccess]? {
        guard isOffered else {
            phase = .ready
            return []
        }
        startedRead += 1
        let readID = startedRead
        let ids = catalog.productIDs
        async let offerRead = try? store.offers(productIDs: ids)
        async let transactionRead = try? store.transactions(productIDs: ids)
        let (loadedOffers, loadedTransactions) = await (offerRead, transactionRead)
        guard !Task.isCancelled else { return nil }
        let rights = loadedTransactions.map { NativeAccessEvaluation.access($0, owner: owner, at: now()) }
        guard readID > appliedRead else { return rights }
        appliedRead = readID
        if let rights { access = rights }
        if let loadedOffers { offers = ids.compactMap { id in loadedOffers.first { $0.id == id } } }
        phase = offers.isEmpty && loadedOffers == nil ? .unavailable : .ready
        return rights
    }

    public func purchase(_ offer: NativeAccessOffer) async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        outcome = nil
        do {
            switch try await store.purchase(productID: offer.id) {
            case .completed(let transaction):
                outcome = transaction.verification == .verified ? .purchased : .notVerified
            case .pending: outcome = .pending
            case .cancelled: break
            }
        } catch {
            outcome = .notConfirmed
        }
        await reload()
    }

    public func restore() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        outcome = nil
        do {
            try await store.restore()
        } catch {
            outcome = .restoreFailed
            await reload()
            return
        }
        guard let rights = await read() else {
            outcome = .restoreFailed
            return
        }
        outcome = rights.contains { $0.isGranted(at: now()) } ? .restored : .nothingToRestore
    }
}
