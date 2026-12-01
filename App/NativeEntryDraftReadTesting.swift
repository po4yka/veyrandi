import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeEntryDraftReadComposition {
    static func store(
        _ original: any NativeEntryDraftImporting, configuration: NativeStoreConfiguration
    ) -> any NativeEntryDraftImporting {
        #if DEBUG
            let enabled = ProcessInfo.processInfo.arguments.contains("-native-test-draft-read-failure")
            if configuration.isolatedNamespace != nil, enabled {
                return NativeEntryDraftReadTesting(original: original)
            }
        #endif
        return original
    }
}

#if DEBUG
    private enum NativeDraftReadTestFailure: Error { case read }
    private actor NativeEntryDraftReadTesting: NativeEntryDraftImporting {
        let original: any NativeEntryDraftImporting
        init(original: any NativeEntryDraftImporting) { self.original = original }
        func read(spaceID: SpaceID) async throws -> [NativeEntryDraft] {
            _ = try await original.read(spaceID: spaceID)
            throw NativeDraftReadTestFailure.read
        }
        func importDrafts(_ drafts: [NativeEntryDraft], requestID: UUID) async throws -> UUID? {
            try await original.importDrafts(drafts, requestID: requestID)
        }
        func save(_ draft: NativeEntryDraft) async throws { try await original.save(draft) }
        func remove(id: UUID, spaceID: SpaceID) async throws {
            try await original.remove(id: id, spaceID: spaceID)
        }
    }
#endif
