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
    private let allowsWrites: Bool
    private let commitObserver: (@Sendable (LedgerCommitStage) throws -> Void)?
    private let container: ModelContainer
    private let gate: LedgerStoreGate

    public init(
        storeURL: URL, spaceID: SpaceID, allowsWrites: Bool = true,
        storageAllowsSave: Bool = true,
        commitObserver: (@Sendable (LedgerCommitStage) throws -> Void)? = nil
    ) throws {
        self.spaceID = spaceID
        gate = LedgerStoreGate.forStore(storeURL)
        self.allowsWrites = allowsWrites
        self.commitObserver = commitObserver
        let schema = Schema([StoredLedgerSnapshot.self])
        let configuration = ModelConfiguration(
            "LocalLedger", schema: schema, url: storeURL,
            allowsSave: storageAllowsSave, cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [configuration])
    }

    public func read(spaceID: SpaceID) async throws -> LedgerBook {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        return try gate.criticalSection.withLock { _ in try load(makeContext()).book }
    }

    public func commit(_ command: LedgerCommand, expectedGeneration: Revision, at instant: Date) async throws
        -> LedgerCommandApplication {
        try gate.criticalSection.withLock { _ in
            try apply(command, expectedGeneration: expectedGeneration, at: instant)
        }
    }

    private func apply(
        _ command: LedgerCommand, expectedGeneration: Revision, at instant: Date
    ) throws -> LedgerCommandApplication {
        guard allowsWrites else { throw LedgerPersistenceError.readOnly }
        try Task.checkCancellation()
        let context = makeContext()
        let current = try load(context)
        if current.book.journal.contains(where: { $0.command.identity.operationID == command.identity.operationID }) {
            return try current.book.applying(command, at: instant)
        }
        guard current.book.generation == expectedGeneration else { throw DomainValidationError.conflict }
        let application = try current.book.applying(command, at: instant)
        let encoded = try LedgerArchive.encode(application.book)
        // Validate the exact representation before changing the command context.
        guard try LedgerArchive.decode(encoded, spaceID: spaceID) == application.book else {
            throw LedgerPersistenceError.invalidArchive
        }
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
        return application
    }

    private func makeContext() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    private func load(_ context: ModelContext) throws -> (book: LedgerBook, record: StoredLedgerSnapshot?) {
        let identifier = spaceID.rawValue
        let descriptor = FetchDescriptor<StoredLedgerSnapshot>(predicate: #Predicate { $0.spaceID == identifier })
        let records = try context.fetch(descriptor)
        guard records.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let record = records.first else { return (try LedgerBook(spaceID: spaceID), nil) }
        return (try LedgerArchive.decode(record.contents, spaceID: spaceID), record)
    }
}
