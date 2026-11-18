public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredLedgerSnapshot {
    @Attribute(.unique) var spaceID: UUID
    var contents: Data
    /// The sync order of each journal command. Empty for a book that never had one, such as a restored book;
    /// the journal position then gives the order.
    var orders: Data
    init(spaceID: UUID, contents: Data, orders: Data = Data()) {
        self.spaceID = spaceID; self.contents = contents; self.orders = orders
    }
}

/// Local-only storage of one validated ledger aggregate and its complete replay/recovery state.
/// Every call uses a new non-autosaving context; model objects never leave this actor.
public actor SwiftDataLedgerRepository: LedgerRepository {
    let spaceID: SpaceID
    private let localOwner: LocalIdentity
    private let proposedStoreID = UUID()
    let allowsWrites: Bool
    let storageAllowsSave: Bool
    private let commitObserver: (@Sendable (LedgerCommitStage) throws -> Void)?
    /// Nil for a store that is never shared. A merge from sync does not pass this check: iCloud already decided.
    private let access: (any NativeSpaceAccessStore)?
    private let container: ModelContainer
    let gate: LedgerStoreGate
    nonisolated let storeURL: URL

    public init(
        storeURL: URL, spaceID: SpaceID, localOwner: LocalIdentity, allowsWrites: Bool = true,
        storageAllowsSave: Bool = true,
        commitObserver: (@Sendable (LedgerCommitStage) throws -> Void)? = nil,
        access: (any NativeSpaceAccessStore)? = nil
    ) throws {
        self.spaceID = spaceID
        self.storeURL = storeURL.standardizedFileURL.resolvingSymlinksInPath()
        self.localOwner = localOwner
        let gate = LedgerStoreGate.forStore(storeURL)
        self.gate = gate
        self.allowsWrites = allowsWrites
        self.storageAllowsSave = storageAllowsSave
        self.commitObserver = commitObserver
        self.access = access
        let schema = Schema([StoredLedgerSnapshot.self, StoredLocalLedgerIdentity.self])
        let configuration = ModelConfiguration(
            "LocalLedger", schema: schema, url: storeURL,
            allowsSave: storageAllowsSave, cloudKitDatabase: .none)
        container = try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            return try ModelContainer(for: schema, configurations: [configuration])
        }
    }

    public func read(spaceID: SpaceID) async throws -> FinancialEngineRead {
        try gate.criticalSection.withLock { _ in try readLocked(spaceID: spaceID) }
    }

    nonisolated func readLocked(spaceID: SpaceID) throws -> FinancialEngineRead {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        try gate.requireActive(spaceID: spaceID)
        let context = makeContext()
        let current = try load(context)
        let identity = current.identity ?? makeIdentity()
        // A read-only repository reports a store without an identity row; only a writer creates the row.
        if current.identity == nil, allowsWrites, storageAllowsSave {
            context.insert(identity)
            do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
        }
        return try engineRead(current.book, identity: identity)
    }

    public func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> LedgerCommitAcceptance {
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            return try applyLocked(command, expectedBasis: expectedBasis, at: instant)
        }
    }

    nonisolated func applyLocked(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        try gate.requireActive(spaceID: spaceID)
        guard allowsWrites else { throw LedgerPersistenceError.readOnly }
        try access?.require(.create, spaceID: spaceID, at: instant)
        try Task.checkCancellation()
        let context = makeContext()
        let current = try load(context)
        let identity = current.identity ?? makeIdentity()
        let currentBasis = try identity.basis(generation: current.book.generation)
        guard expectedBasis.spaceID == currentBasis.spaceID,
            expectedBasis.storeID == currentBasis.storeID, expectedBasis.principal == currentBasis.principal,
            expectedBasis.accessRevision == currentBasis.accessRevision
        else { throw DomainValidationError.conflict }
        if current.book.journal.contains(where: { $0.command.identity.operationID == command.identity.operationID }) {
            let application = try current.book.applying(command, at: instant)
            return try .init(application: application, read: engineRead(application.book, identity: identity))
        }
        guard currentBasis == expectedBasis else { throw DomainValidationError.conflict }
        try requireTrustedFundingBasis(command, currentBasis: currentBasis)
        let application = try current.book.applying(command, at: instant)
        let encoded = try LedgerArchive.encode(application.book)
        // Validate the exact representation before changing the command context.
        guard try LedgerArchive.decode(encoded, spaceID: spaceID) == application.book else {
            throw LedgerPersistenceError.invalidArchive
        }
        // The new command takes the next order after the newest command that this device has.
        var orders = try Self.orders(current.record?.orders, journal: current.book.journal)
        let newest = orders.values.max() ?? 0
        guard newest < NativeSyncCommand.maximumOrder else { throw DomainValidationError.outOfRange("sync order") }
        orders[command.identity.operationID] = newest + 1
        let encodedOrders = try Self.encode(orders)
        if current.identity == nil { context.insert(identity) }
        if let record = current.record {
            record.contents = encoded; record.orders = encodedOrders
        } else {
            context.insert(StoredLedgerSnapshot(spaceID: spaceID.rawValue, contents: encoded, orders: encodedOrders))
        }
        do {
            try commitObserver?(.beforeSave)
            try Task.checkCancellation()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        // The operation is durable here. Failure after this boundary leaves its prior result discoverable.
        try commitObserver?(.afterSaveBeforeAcknowledgement)
        return try .init(application: application, read: engineRead(application.book, identity: identity))
    }

    // swiftlint:disable:next cyclomatic_complexity
    private nonisolated func requireTrustedFundingBasis(
        _ command: LedgerCommand, currentBasis: CalculationReadBasis
    ) throws {
        for operation in command.operations {
            let reviewedBasis: CalculationReadBasis? =
                switch operation {
                case .reviewedSubscription(let review): review.basis
                case .reviewedInvestmentOpening(let review): review.basis
                case .reviewedInvestmentTrade(let review): review.basis
                case .reviewedInvestmentReversal(let review): review.basis
                case .reviewedInvestmentAction(let review): review.basis
                case .reviewedInvestmentActionReversal(let review): review.basis
                case .reviewedDebtSettlement(let review): review.basis
                case .reviewedDebtSettlementChange(let review): review.basis
                case .receivedCashAssignment(let review): review.basis
                case .reviewedFundingUse(let review): review.basis
                case .reviewedPlanFundingUse(let review): review.basis
                case .reviewedGoalRelease(let review): review.basis
                default: nil
                }
            if let reviewedBasis, reviewedBasis != currentBasis { throw DomainValidationError.conflict }
        }
    }

    nonisolated func engineRead(
        _ book: LedgerBook, identity: StoredLocalLedgerIdentity
    ) throws -> FinancialEngineRead {
        try .init(ledger: book, basis: identity.basis(generation: book.generation))
    }

    nonisolated func makeIdentity() -> StoredLocalLedgerIdentity {
        .init(spaceID: spaceID, storeID: proposedStoreID, owner: localOwner)
    }

    nonisolated func makeContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    nonisolated func load(_ context: ModelContext) throws -> (
        book: LedgerBook, record: StoredLedgerSnapshot?, identity: StoredLocalLedgerIdentity?
    ) {
        let identifier = spaceID.rawValue
        let headers = try context.fetch(
            FetchDescriptor<StoredLocalLedgerIdentity>(
                predicate: #Predicate { $0.spaceID == identifier }))
        guard headers.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        let identity = headers.first
        try identity?.require(owner: localOwner, space: spaceID)
        let descriptor = FetchDescriptor<StoredLedgerSnapshot>(predicate: #Predicate { $0.spaceID == identifier })
        let records = try context.fetch(descriptor)
        guard records.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let record = records.first else { return (try LedgerBook(spaceID: spaceID), nil, identity) }
        guard identity != nil else { throw LedgerPersistenceError.invalidArchive }
        return (try LedgerArchive.decode(record.contents, spaceID: spaceID), record, identity)
    }
}
