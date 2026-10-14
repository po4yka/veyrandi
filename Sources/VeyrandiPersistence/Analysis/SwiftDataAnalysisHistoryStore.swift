public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredAnalysisRun {
    @Attribute(.unique) var id: UUID
    var space: UUID
    var principal: UUID
    var ledgerStore: UUID
    var contents: Data
    init(record: NativeAnalysisRecord, contents: Data) {
        id = record.prepared.request.run.id.rawValue
        space = record.prepared.source.spaceID.rawValue
        principal = record.prepared.source.principal.rawValue
        ledgerStore = record.prepared.source.storeID
        self.contents = contents
    }
}

public actor SwiftDataAnalysisHistoryStore: NativeAnalysisHistoryStore {
    private let container: ModelContainer
    private let gate: LedgerStoreGate
    private let spaceID: SpaceID
    public init(storeURL: URL, spaceID: SpaceID, storageAllowsSave: Bool = true) throws {
        let gate = LedgerStoreGate.forStore(storeURL)
        self.gate = gate; self.spaceID = spaceID
        let schema = Schema([StoredAnalysisRun.self])
        let configuration = ModelConfiguration(
            "AnalysisHistory", schema: schema, url: storeURL, allowsSave: storageAllowsSave,
            cloudKitDatabase: .none)
        container = try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            return try ModelContainer(for: schema, configurations: [configuration])
        }
    }
    public func records(
        spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID
    ) throws -> [NativeAnalysisRecord] {
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: self.spaceID)
            guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
            try Task.checkCancellation()
            let space = spaceID.rawValue, owner = principal.rawValue
            let descriptor = FetchDescriptor<StoredAnalysisRun>(
                predicate: #Predicate { $0.space == space && $0.principal == owner && $0.ledgerStore == storeID })
            return try context().fetch(descriptor).map { row in
                let record = try decode(row)
                guard record.state == .generating else { return record }
                return .init(prepared: record.prepared, state: .unknown, revision: record.revision)
            }.sorted { $0.prepared.capturedAt > $1.prepared.capturedAt }
        }
    }
    public func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) throws -> NativeAnalysisRecord {
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            guard record.prepared.source.spaceID == spaceID else { throw DomainValidationError.scopeMismatch }
            try Task.checkCancellation(); try record.validate()
            let context = context(), id = record.prepared.request.run.id.rawValue
            let rows = try context.fetch(FetchDescriptor<StoredAnalysisRun>(predicate: #Predicate { $0.id == id }))
            guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
            if let row = rows.first {
                let current = try decode(row)
                let samePayload =
                    current.prepared == record.prepared && current.state == record.state
                    && current.selection == record.selection && current.failure == record.failure
                if samePayload { return current }
                guard current.prepared == record.prepared, current.state == .generating,
                    current.revision == expectedRevision, record.state != .generating, record.state != .unknown,
                    record.revision == current.revision
                else { throw DomainValidationError.conflict }
                let accepted = NativeAnalysisRecord(
                    prepared: record.prepared, state: record.state, selection: record.selection,
                    failure: record.failure, revision: try current.revision.advanced())
                row.contents = try encode(accepted)
                try commit(context)
                return accepted
            }
            guard expectedRevision == nil, record.state == .generating, record.revision == .initial else {
                throw DomainValidationError.conflict
            }
            context.insert(StoredAnalysisRun(record: record, contents: try encode(record)))
            try commit(context)
            return record
        }
    }
    private func context() -> ModelContext {
        let context = ModelContext(container); context.autosaveEnabled = false; return context
    }
    private func encode(_ record: NativeAnalysisRecord) throws -> Data {
        let wire = AnalysisWireRecord(record)
        guard try wire.value() == record else { throw LedgerPersistenceError.invalidArchive }
        return try JSONEncoder().encode(wire)
    }
    private func decode(_ row: StoredAnalysisRun) throws -> NativeAnalysisRecord {
        let record = try JSONDecoder().decode(AnalysisWireRecord.self, from: row.contents).value()
        let source = record.prepared.source
        guard row.id == record.prepared.request.run.id.rawValue, row.space == source.spaceID.rawValue,
            row.principal == source.principal.rawValue, row.ledgerStore == source.storeID
        else { throw LedgerPersistenceError.invalidArchive }
        return record
    }
    private func commit(_ context: ModelContext) throws {
        do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
    }
}
