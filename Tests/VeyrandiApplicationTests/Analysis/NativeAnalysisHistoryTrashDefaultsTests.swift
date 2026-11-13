import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// A history store that implements only records and saves, so it takes the Trash defaults of the protocol.
private actor TrashlessHistoryStore: NativeAnalysisHistoryStore {
    func records(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID) async throws
        -> [NativeAnalysisRecord]
    { [] }

    func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) async throws -> NativeAnalysisRecord {
        record
    }
}

@Suite("Analysis history without Trash")
struct NativeAnalysisHistoryTrashDefaultsTests {
    private let store = TrashlessHistoryStore()
    private let instant = Date(timeIntervalSince1970: 1_790_208_000)

    @Test("A store without Trash refuses to move a run to Trash")
    func trashIsRefused() async {
        await #expect(throws: DomainValidationError.invalidState("history trash")) {
            try await store.trash(runID: EntityID(), until: instant)
        }
    }

    @Test("A store without Trash refuses to restore a run")
    func restoreIsRefused() async {
        await #expect(throws: DomainValidationError.invalidState("history trash")) {
            try await store.restore(runID: EntityID(), at: instant)
        }
    }

    @Test("A store without Trash lists no runs in Trash")
    func trashIsEmpty() async throws {
        let runs = try await store.trashed(spaceID: SpaceID(), principal: EntityID(), storeID: UUID(), at: instant)
        #expect(runs.isEmpty)
    }
}
