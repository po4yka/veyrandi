import Foundation
import VeyrandiApplication
import VeyrandiCore

/// Planning draft write-failure injection is available only inside a validated isolated native test store.
enum NativePlanningDraftWriteComposition {
    static func store(
        _ original: any NativePlanningDraftStore, configuration: NativeStoreConfiguration
    ) -> any NativePlanningDraftStore {
        #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            if configuration.isolatedNamespace != nil {
                if arguments.contains("-native-test-planning-draft-write-failure") {
                    return NativePlanningDraftWriteTesting(original: original, mode: .denied)
                }
                if arguments.contains("-native-test-planning-draft-stale-write") {
                    return NativePlanningDraftWriteTesting(original: original, mode: .stale)
                }
            }
        #endif
        return original
    }
}

#if DEBUG
    private enum NativePlanningDraftWriteTestFailure: Error { case denied }
    private actor NativePlanningDraftWriteTesting: NativePlanningDraftStore {
        enum Mode { case denied, stale }
        let original: any NativePlanningDraftStore
        let mode: Mode
        init(original: any NativePlanningDraftStore, mode: Mode) { self.original = original; self.mode = mode }
        func read(spaceID: SpaceID) async throws -> [NativePlanningDraft] {
            try await original.read(spaceID: spaceID)
        }
        func save(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws -> NativePlanningDraft {
            switch mode {
            case .denied:
                throw NativePlanningDraftWriteTestFailure.denied
            case .stale:
                // A second editor accepts the stored draft first, so this write compares a stale revision.
                if let stored = try await original.read(spaceID: draft.spaceID).first(where: { $0.id == draft.id }) {
                    _ = try await original.save(stored, expectedRevision: stored.revision)
                }
                return try await original.save(draft, expectedRevision: expectedRevision)
            }
        }
        func discard(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws {
            try await original.discard(draft, expectedRevision: expectedRevision)
        }
    }
#endif
