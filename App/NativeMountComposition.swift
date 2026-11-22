import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

/// Builds the services of the financial mount that need no view state. `NativeAppView` supplies the callbacks.
@MainActor
enum NativeMountComposition {
    static func overviewSession(
        store: any NativeOverviewStore, read: FinancialEngineRead, namespace: UUID?
    ) async -> NativeOverviewContentSession {
        var scopedStore = store
        #if DEBUG
            scopedStore = NativeOverviewTestComposition.store(store, namespace: namespace, read: read)
        #endif
        let session = NativeOverviewContentSession(
            store: scopedStore, scope: .init(ownerID: read.basis.principal, spaceID: read.basis.spaceID))
        await session.load()
        return session
    }

    static func deletionServices(
        registry: SwiftDataLocalDataRegistry, configuration: NativeStoreConfiguration,
        deliveries: SwiftDataDeferredDeliveryStore, aiPreferences: SwiftDataAIPreferencesStore, isExample: Bool
    ) -> NativeDataDeletionServices {
        .init(
            registry: registry,
            cleanup: NativeDataAggregateDeletionRecovery(
                registry: registry, files: registry, deliveries: deliveries,
                aiPreferences: aiPreferences),
            source: source(registry: registry, configuration: configuration),
            copies: NativeSyncComposition.copyDeletion(configuration, isExample: isExample))
    }

    static func restoreServices(
        registry: SwiftDataLocalDataRegistry, configuration: NativeStoreConfiguration
    ) throws -> NativeDataRestoreServices {
        var restoreStore: any NativeLocalRestoreRecoveryStore = registry
        #if DEBUG
            restoreStore = try NativeRestorePreparationTesting.store(registry: registry, configuration: configuration)
        #endif
        let archives = NativeDataArchiveEncoder()
        let backup = CryptoKitNativeBackupProtection()
        return .init(
            registry: registry, store: restoreStore,
            preparation: .init(files: NativeLocalBackupFileReader(), encoder: archives, protection: backup),
            recovery: .init(
                store: restoreStore, encoding: NativeLocalRestoreIntentCodec(), archives: archives,
                backup: backup, protection: CryptoKitRestoreIntentProtection()),
            source: source(registry: registry, configuration: configuration))
    }

    /// Reads one book of the registry through its own stores.
    private static func source(
        registry: SwiftDataLocalDataRegistry, configuration: NativeStoreConfiguration
    ) -> @Sendable (SpaceID) async throws -> FinancialEngineRead {
        { spaceID in
            let current = try await registry.read()
            guard let descriptor = current.books.first(where: { $0.spaceID == spaceID }) else {
                throw DomainValidationError.scopeMismatch
            }
            var selected = configuration
            selected.selectedBook = descriptor
            return try await selected.open().ledger.read(spaceID: spaceID)
        }
    }
}
