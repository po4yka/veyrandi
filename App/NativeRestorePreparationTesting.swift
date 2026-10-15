#if DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiPersistence

    enum NativeRestorePreparationTesting {
        static func store(
            registry: SwiftDataLocalDataRegistry, configuration: NativeStoreConfiguration
        ) throws -> any NativeLocalRestoreRecoveryStore {
            let arguments = ProcessInfo.processInfo.arguments
            guard configuration.isolatedNamespace != nil,
                let index = arguments.firstIndex(of: "-native-test-restore-retain"),
                arguments.indices.contains(index + 1)
            else { return registry }
            let stage: LedgerCommitStage
            switch arguments[index + 1] {
            case "before-save": stage = .beforeSave
            case "lost-ack": stage = .afterSaveBeforeAcknowledgement
            default: return registry
            }
            let faulted = try SwiftDataLocalDataRegistry(
                rootURL: configuration.rootURL, currentLedgerURL: configuration.url,
                currentSpaceID: configuration.spaceID, owner: configuration.localOwner,
                commitObserver: { observed in
                    if observed == stage { throw NativeRestoreRetentionFailure.injected }
                })
            return NativeRestoreRetentionTestingStore(registry: registry, faulted: faulted)
        }
    }

    private enum NativeRestoreRetentionFailure: Error { case injected }

    /// Injects one real storage acknowledgement boundary; every outcome uses the actual registry.
    private actor NativeRestoreRetentionTestingStore: NativeLocalRestoreRecoveryStore {
        let registry: SwiftDataLocalDataRegistry
        let faulted: SwiftDataLocalDataRegistry
        private var used = false
        init(registry: SwiftDataLocalDataRegistry, faulted: SwiftDataLocalDataRegistry) {
            self.registry = registry; self.faulted = faulted
        }
        func inspectRestorePreparation(
            _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
        ) async throws -> NativeLocalRestorePreparationLookup {
            try await registry.inspectRestorePreparation(original, expected: expected)
        }
        func retain(_ intent: NativeProtectedLocalRestore, review: NativeReviewedLocalRestore) async throws {
            let selected = used ? registry : faulted
            used = true
            try await selected.retain(intent, review: review)
        }
        func pendingRestores() async throws -> [NativeProtectedLocalRestore] {
            try await registry.pendingRestores()
        }
        func pendingRestore(operationID: UUID) async throws -> NativeProtectedLocalRestore? {
            try await registry.pendingRestore(operationID: operationID)
        }
        func executeRetained(
            _ review: NativeReviewedLocalRestore, intent: NativeProtectedLocalRestore, at instant: Date
        ) async throws -> NativeLocalRestoreAcceptance {
            try await registry.executeRetained(review, intent: intent, at: instant)
        }
        func abandonRestore(
            _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
        ) async throws -> NativeLocalRestoreLookup? {
            try await registry.abandonRestore(original, expected: expected)
        }
        func restoreResults() async throws -> [NativeLocalRestoreLookup] { try await registry.restoreResults() }
    }
#endif
