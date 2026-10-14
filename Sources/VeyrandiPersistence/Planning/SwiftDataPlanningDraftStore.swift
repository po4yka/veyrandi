public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredPlanningDraft {
    @Attribute(.unique) var id: UUID
    var spaceID: UUID
    var revision: UInt64
    var contents: Data
    init(id: UUID, spaceID: UUID, revision: UInt64, contents: Data) {
        self.id = id; self.spaceID = spaceID; self.revision = revision; self.contents = contents
    }
}

/// Drafts have a separate local lifecycle; this repository never accepts financial commands.
public actor SwiftDataPlanningDraftStore: NativePlanningDraftStore {
    private let spaceID: SpaceID
    private let container: ModelContainer
    private let gate: LedgerStoreGate
    public init(storeURL: URL, spaceID: SpaceID, storageAllowsSave: Bool = true) throws {
        self.spaceID = spaceID
        let gate = LedgerStoreGate.forStore(storeURL)
        self.gate = gate
        let schema = Schema([StoredPlanningDraft.self])
        let configuration = ModelConfiguration(
            "NativePlanningDrafts", schema: schema, url: storeURL,
            allowsSave: storageAllowsSave, cloudKitDatabase: .none)
        container = try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            return try ModelContainer(for: schema, configurations: [configuration])
        }
    }
    public func read(spaceID: SpaceID) async throws -> [NativePlanningDraft] {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        return try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let scope = spaceID.rawValue
            let query = FetchDescriptor<StoredPlanningDraft>(predicate: #Predicate { $0.spaceID == scope })
            return try context().fetch(query).map { try decode($0) }.sorted { $0.id.uuidString < $1.id.uuidString }
        }
    }
    public func save(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws -> NativePlanningDraft {
        guard draft.spaceID == spaceID else { throw DomainValidationError.scopeMismatch }
        guard draft.revision == expectedRevision else { throw DomainValidationError.conflict }
        return try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let context = context()
            let row = try record(draft.id, context: context)
            if let row {
                let prior = try decode(row)
                guard prior.revision == expectedRevision else { throw DomainValidationError.conflict }
                try draft.requireContinuation(of: prior)
            } else {
                guard expectedRevision == .initial else { throw DomainValidationError.conflict }
            }
            let accepted = try NativePlanningDraft(
                id: draft.id, sourceBasis: draft.sourceBasis, units: draft.units,
                content: draft.content, inputLocaleIdentifier: draft.inputLocaleIdentifier,
                revision: expectedRevision.advanced(), preparedReference: draft.preparedReference)
            let wire = PlanningWireDraft(accepted)
            guard try wire.value() == accepted else { throw LedgerPersistenceError.invalidArchive }
            let data = try JSONEncoder().encode(wire)
            guard data.count <= 4 * 1024 * 1024 else { throw DomainValidationError.outOfRange("planning draft size") }
            if let row {
                row.contents = data; row.revision = accepted.revision.rawValue
            } else {
                context.insert(
                    StoredPlanningDraft(
                        id: draft.id, spaceID: spaceID.rawValue,
                        revision: accepted.revision.rawValue, contents: data))
            }
            do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
            return accepted
        }
    }
    public func discard(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws {
        guard draft.spaceID == spaceID else { throw DomainValidationError.scopeMismatch }
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            let context = context()
            guard let row = try record(draft.id, context: context), try decode(row) == draft,
                draft.revision == expectedRevision
            else { throw DomainValidationError.conflict }
            context.delete(row)
            do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
        }
    }
    private func context() -> ModelContext {
        let context = ModelContext(container); context.autosaveEnabled = false; return context
    }
    private func record(_ id: UUID, context: ModelContext) throws -> StoredPlanningDraft? {
        let rows = try context.fetch(FetchDescriptor<StoredPlanningDraft>(predicate: #Predicate { $0.id == id }))
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return nil }
        guard row.spaceID == spaceID.rawValue else { throw DomainValidationError.scopeMismatch }
        return row
    }
    private func decode(_ row: StoredPlanningDraft) throws -> NativePlanningDraft {
        guard row.spaceID == spaceID.rawValue, row.contents.count <= 4 * 1024 * 1024 else {
            throw LedgerPersistenceError.invalidArchive
        }
        let draft = try JSONDecoder().decode(PlanningWireDraft.self, from: row.contents).value()
        guard draft.id == row.id, draft.spaceID == spaceID, draft.revision.rawValue == row.revision else {
            throw LedgerPersistenceError.invalidArchive
        }
        return draft
    }
}
