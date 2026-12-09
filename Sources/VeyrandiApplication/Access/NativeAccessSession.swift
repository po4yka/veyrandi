public import Foundation
public import Observation
public import VeyrandiCore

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

    public func isGranted(productID: String) -> Bool {
        access.contains { $0.id == productID && $0.isGranted(at: now()) }
    }

    public var hasLapsedAccess: Bool { access.contains { !$0.isGranted(at: now()) } }

    public var hasSubscription: Bool { access.contains(where: \.isSubscription) }

    public func offer(for access: NativeProductAccess) -> NativeAccessOffer? { offers.first { $0.id == access.id } }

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

    private func read() async -> [NativeProductAccess]? {
        guard isOffered else {
            phase = .ready
            return []
        }
        startedRead += 1
        let readID = startedRead
        let ids = catalog.productIDs
        async let offerRead = loadOffers(ids)
        async let transactionRead = loadTransactions(ids)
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

    private func loadOffers(_ ids: [String]) async -> [NativeAccessOffer]? {
        do {
            return try await store.offers(productIDs: ids)
        } catch {
            NativeFailureLog.record("Access offers loading", error)
            return nil
        }
    }

    private func loadTransactions(_ ids: [String]) async -> [NativeAccessTransaction]? {
        do {
            return try await store.transactions(productIDs: ids)
        } catch {
            NativeFailureLog.record("Access transactions loading", error)
            return nil
        }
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
