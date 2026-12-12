public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

public actor SwiftDataLedgerRepository: LedgerRepository {
    let spaceID: SpaceID
    private let localOwner: LocalIdentity
    private let proposedStoreID = UUID()
    let allowsWrites: Bool
    let storageAllowsSave: Bool
    private let commitObserver: (@Sendable (LedgerCommitStage) throws -> Void)?
    let access: (any NativeSpaceAccessStore)?
    private let clock: @Sendable () -> Date
    private let attachmentsURL: URL?
    private let syncRoot: URL?
    private var cleanedEvents: Set<EntityID<LedgerEvent>> = []
    private var cleanedOperations: Set<UUID> = []
    private let cached = Mutex<(token: UUID, book: LedgerBook)?>(nil)
    private let container: ModelContainer
    let gate: LedgerStoreGate
    nonisolated let storeURL: URL
    nonisolated var writeStores: [URL] {
        guard let disk = access as? NativeSpaceAccessDisk else { return [storeURL] }
        return [storeURL, disk.file(spaceID)]
    }
    nonisolated var bookDirectory: URL { storeURL.deletingLastPathComponent() }

    public init(
        storeURL: URL, spaceID: SpaceID, localOwner: LocalIdentity, allowsWrites: Bool = true,
        storageAllowsSave: Bool = true,
        commitObserver: (@Sendable (LedgerCommitStage) throws -> Void)? = nil,
        access: (any NativeSpaceAccessStore)? = nil, attachmentsURL: URL? = nil, syncRoot: URL? = nil,
        clock: @escaping @Sendable () -> Date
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
        self.clock = clock
        self.attachmentsURL = attachmentsURL
        self.syncRoot = syncRoot
        let schema = LedgerRows.schema
        let configuration = ModelConfiguration(
            "LocalLedger", schema: schema, url: storeURL,
            allowsSave: storageAllowsSave, cloudKitDatabase: .none)
        container = try gate.withLock {
            try gate.requireActive(spaceID: spaceID)
            let opened = try ModelContainer(for: schema, configurations: [configuration])
            if storageAllowsSave { try NativeBookDirectory.protectSQLite(at: storeURL) }
            return opened
        }
    }

    public func read(spaceID: SpaceID) async throws -> FinancialEngineRead {
        let result = try gate.withLock { try readLocked(spaceID: spaceID) }
        try await retirePayloads(in: result.ledger)
        return result
    }

    func retirePayloads(in book: LedgerBook) async throws {
        guard allowsWrites, storageAllowsSave, !book.execution.purgedEventIDs.isEmpty else { return }
        let pending = book.execution.purgedEventIDs.subtracting(cleanedEvents)
        if let attachmentsURL, !pending.isEmpty {
            let store = try SwiftDataAttachmentStore(storeURL: attachmentsURL, spaceID: spaceID)
            try await store.retireEvents(pending)
        }
        if let syncRoot, !pending.isEmpty || !book.execution.purgedOperationIDs.isSubset(of: cleanedOperations) {
            try await NativeSyncStateDisk(root: syncRoot).retirePayloads(in: book)
            cleanedOperations.formUnion(book.execution.purgedOperationIDs)
        }
        cleanedEvents.formUnion(pending)
    }

    nonisolated func readLocked(spaceID: SpaceID) throws -> FinancialEngineRead {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        try gate.requireActive(spaceID: spaceID)
        let context = makeContext()
        let current = try load(context)
        let identity = current.identity ?? makeIdentity()
        if current.identity == nil, allowsWrites, storageAllowsSave {
            context.insert(identity)
            do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
        }
        return try engineRead(current.book, identity: identity)
    }

    public func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> LedgerCommitAcceptance {
        try LedgerStoreGate.withOrderedStores(writeStores) {
            try gate.requireActive(spaceID: spaceID)
            return try applyLocked(command, expectedBasis: expectedBasis, at: instant)
        }
    }

    nonisolated func applyLocked(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        try gate.requireActive(spaceID: spaceID)
        guard allowsWrites else { throw LedgerPersistenceError.readOnly }
        try Task.checkCancellation()
        let context = makeContext()
        let current = try load(context)
        try access?.require(current.book.requiredPermissions(for: command), spaceID: spaceID, at: instant)
        let identity = current.identity ?? makeIdentity()
        let currentBasis = try identity.basis(generation: current.book.generation)
        guard expectedBasis.spaceID == currentBasis.spaceID,
            expectedBasis.storeID == currentBasis.storeID, expectedBasis.principal == currentBasis.principal,
            expectedBasis.accessRevision == currentBasis.accessRevision
        else { throw DomainValidationError.conflict }
        if current.book.receipt(for: command.identity.operationID) != nil {
            let application = try current.book.applying(command, at: instant)
            return try .init(application: application, read: engineRead(application.book, identity: identity))
        }
        guard currentBasis == expectedBasis else { throw DomainValidationError.conflict }
        if command.operations.contains(where: {
            if case .event(let event) = $0 { event.isBilateralSide } else { false }
        }) {
            throw DomainValidationError.invalidState("bilateral transfer requires both books")
        }
        try requireTrustedFundingBasis(command, currentBasis: currentBasis)
        let application = try current.book.applying(command, at: instant)
        let header = current.record ?? StoredLedgerHead(spaceID: spaceID.rawValue)
        guard header.newestOrder < NativeSyncCommand.maximumOrder else {
            throw DomainValidationError.outOfRange("sync order")
        }
        if current.identity == nil { context.insert(identity) }
        if current.record == nil { context.insert(header) }
        try LedgerRows.write(application.book, replacing: current.book, header: header, in: context, committed: command)
        header.newestOrder += 1
        do {
            try commitObserver?(.beforeSave)
            try Task.checkCancellation()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        cached.withLock { $0 = (header.token, application.book) }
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

}

extension SwiftDataLedgerRepository {
    nonisolated func makeContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    nonisolated func load(_ context: ModelContext) throws -> (
        book: LedgerBook, record: StoredLedgerHead?, identity: StoredLocalLedgerIdentity?
    ) {
        let identifier = spaceID.rawValue
        let headers = try context.fetch(
            FetchDescriptor<StoredLocalLedgerIdentity>(
                predicate: #Predicate { $0.spaceID == identifier }))
        guard headers.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        let identity = headers.first
        try identity?.require(owner: localOwner, space: spaceID)
        let descriptor = FetchDescriptor<StoredLedgerHead>(predicate: #Predicate { $0.spaceID == identifier })
        let records = try context.fetch(descriptor)
        guard records.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let record = records.first else { return (try LedgerRows.emptyBook(spaceID, in: context), nil, identity) }
        guard identity != nil else { throw LedgerPersistenceError.invalidArchive }
        let token = record.token
        let retained: LedgerBook
        if let book = cached.withLock({ $0?.token == token ? $0?.book : nil }) {
            retained = book
        } else {
            retained = try LedgerRows.read(record, in: context)
        }
        let accepted = try LedgerPreparedTransfer.resolve(
            retained, header: record, context: context,
            storeURL: storeURL, canMaterialize: storageAllowsSave && allowsWrites)
        let book = try accepted.purgingExpiredTrash(at: clock())
        if book.generation != accepted.generation {
            if allowsWrites, storageAllowsSave {
                try compact(book, replacing: accepted, header: record, in: context)
            } else {
                return (book, record, identity)
            }
        }
        let currentToken = record.token
        if record.preparedTransfer == nil { cached.withLock { $0 = (currentToken, book) } }
        return (book, record, identity)
    }

    private nonisolated func compact(
        _ book: LedgerBook, replacing old: LedgerBook, header: StoredLedgerHead, in context: ModelContext
    ) throws {
        let surviving = Set(book.journal.map(\.command.identity.operationID))
        let orders = try Self.orders(header.orders, journal: old.journal).filter { surviving.contains($0.key) }
        let commands = try Self.syncCommands(old, orders: header.orders)
        let canSync = try Self.canRebuild(old, commands: commands, snapshot: header.syncSnapshot)
        let held = try Self.heldCommands(header.rejectedCommands)
        let survivingHeld = held.filter { command in
            guard !book.execution.purgedOperationIDs.contains(command.operationID) else { return false }
            guard let decoded = NativeSyncPayloadWire.decodeHeld(command.payload, known: book.units) else {
                return true
            }
            return !book.referencesPurgedEvent(decoded)
        }
        header.rejectedCommands = try JSONEncoder().encode(survivingHeld)
        if canSync {
            let restoration = try header.syncSnapshot.flatMap {
                try LedgerSyncSnapshot.Basis($0, space: spaceID).restoration
            }
            header.syncSnapshot = try LedgerSyncSnapshot.encode(book, orders: orders, restoration: restoration)
        } else {
            header.syncSnapshot = nil
        }
        header.orders = try Self.encode(orders)
        header.newestOrder = orders.values.max() ?? 0
        try LedgerRows.write(book, replacing: old, header: header, in: context)
        do {
            try Task.checkCancellation()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
