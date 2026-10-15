import Foundation
import VeyrandiApplication
import VeyrandiCore

/// Read-failure injection is available only inside a validated isolated native test store.
enum NativeEntryDraftReadComposition {
    static func store(
        _ original: any NativeEntryDraftStore, configuration: NativeStoreConfiguration
    ) -> any NativeEntryDraftStore {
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
    private actor NativeEntryDraftReadTesting: NativeEntryDraftStore {
        let original: any NativeEntryDraftStore
        init(original: any NativeEntryDraftStore) { self.original = original }
        func read(spaceID: SpaceID) async throws -> [NativeEntryDraft] {
            _ = try await original.read(spaceID: spaceID)
            throw NativeDraftReadTestFailure.read
        }
        func save(_ draft: NativeEntryDraft) async throws { try await original.save(draft) }
        func remove(id: UUID, spaceID: SpaceID) async throws {
            try await original.remove(id: id, spaceID: spaceID)
        }
    }
#endif
