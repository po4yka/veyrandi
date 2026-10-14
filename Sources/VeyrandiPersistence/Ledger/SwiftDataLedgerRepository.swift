public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredLedgerSnapshot {
    @Attribute(.unique) var spaceID: UUID
    var contents: Data
    init(spaceID: UUID, contents: Data) { self.spaceID = spaceID; self.contents = contents }
}

/// Local-only storage of one validated ledger aggregate and its complete replay/recovery state.
/// Every call uses a new non-autosaving context; model objects never leave this actor.
public actor SwiftDataLedgerRepository: LedgerRepository {
    private let spaceID: SpaceID
    private let localOwner: LocalIdentity
    private let proposedStoreID = UUID()
    private let allowsWrites: Bool
    private let commitObserver: (@Sendable (LedgerCommitStage) throws -> Void)?
    private let container: ModelContainer
    private let gate: LedgerStoreGate

    public init(
        storeURL: URL, spaceID: SpaceID, localOwner: LocalIdentity, allowsWrites: Bool = true,
        storageAllowsSave: Bool = true,
        commitObserver: (@Sendable (LedgerCommitStage) throws -> Void)? = nil
    ) throws {
        self.spaceID = spaceID
        self.localOwner = localOwner
        gate = LedgerStoreGate.forStore(storeURL)
        self.allowsWrites = allowsWrites
        self.commitObserver = commitObserver
        let schema = Schema([StoredLedgerSnapshot.self, StoredLocalLedgerIdentity.self])
        let configuration = ModelConfiguration(
            "LocalLedger", schema: schema, url: storeURL,
            allowsSave: storageAllowsSave, cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [configuration])
    }

    public func read(spaceID: SpaceID) async throws -> FinancialEngineRead {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        return try gate.criticalSection.withLock { _ in
            let context = makeContext()
            let current = try load(context)
            let identity = current.identity ?? makeIdentity()
            if current.identity == nil {
                context.insert(identity)
                do {
                    try Task.checkCancellation()
                    try context.save()
                } catch {
                    context.rollback()
                    throw error
                }
            }
            return try engineRead(current.book, identity: identity)
        }
    }

    public func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> LedgerCommitAcceptance {
        try gate.criticalSection.withLock { _ in
            try apply(command, expectedBasis: expectedBasis, at: instant)
        }
    }

    private func apply(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        guard allowsWrites else { throw LedgerPersistenceError.readOnly }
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
        if current.identity == nil { context.insert(identity) }
        if let record = current.record {
            record.contents = encoded
        } else {
            context.insert(StoredLedgerSnapshot(spaceID: spaceID.rawValue, contents: encoded))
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

    private func requireTrustedFundingBasis(_ command: LedgerCommand, currentBasis: CalculationReadBasis) throws {
        for operation in command.operations {
            switch operation {
            case .receivedCashAssignment(let review):
                guard review.basis == currentBasis else { throw DomainValidationError.conflict }
            case .reviewedFundingUse(let review):
                guard review.basis == currentBasis else { throw DomainValidationError.conflict }
            default: break
            }
        }
    }

    private func engineRead(_ book: LedgerBook, identity: StoredLocalLedgerIdentity) throws -> FinancialEngineRead {
        try .init(ledger: book, basis: identity.basis(generation: book.generation))
    }

    private func makeIdentity() -> StoredLocalLedgerIdentity {
        .init(spaceID: spaceID, storeID: proposedStoreID, owner: localOwner)
    }

    private func makeContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    private func load(_ context: ModelContext) throws -> (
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
