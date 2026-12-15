import AppKit
import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiPresentation

extension MacBookStore {
    @concurrent func dataExport(mayDisclose: @escaping @MainActor @Sendable () -> Bool) async throws
        -> NativeDataExportSession
    {
        let books = try await registry.read().books
        let resolver = try NativeDataSnapshotSourceResolver(books: books) { book in
            try await self.archiveSource(book)
        }
        let deliveries = SwiftDataDeferredDeliveryStore(
            rootURL: root, owner: owner,
            protection: CryptoKitDataOperationalProtection(keys: try NativeDataOperationalKeychain()))
        let access = NativeSpaceAccessDisk(root: root)
        let service = NativeDataSnapshotService(
            registry: registry, source: { try await resolver.source(spaceID: $0) },
            preferences: .init(
                entry: try SwiftDataEntryDefaultsStore(storeURL: root.appending(path: "entry-defaults.sqlite")),
                currency: currency,
                notifications: try SwiftDataNotificationStore(storeURL: root.appending(path: "notifications.sqlite")),
                presentation: .init(
                    appearance: try SwiftDataAppearanceStore(storeURL: root.appending(path: "appearance.sqlite")),
                    interface: try SwiftDataInterfaceStore(storeURL: root.appending(path: "interface.sqlite")),
                    authenticationPreference: { false })),
            restoreIntents: registry, deliveryHistory: deliveries, access: access)
        return await NativeDataExportSession(
            registry: registry, access: access, source: { try await resolver.source(spaceID: $0) },
            services: .init(
                preparation: .init(
                    encoder: NativeDataArchiveEncoder(), protection: CryptoKitNativeBackupProtection(),
                    recordCSV: NativeRecordCSVEncoder()), verification: NativeLocalDataDeliveryVerifier(),
                deliveryStore: deliveries),
            capture: { try await service.capture(spaceIDs: $0, at: $1, format: $2) }, now: Date.init,
            mayDisclose: mayDisclose)
    }

    @concurrent private func archiveSource(_ book: NativeLocalBook) async throws -> NativeDataSnapshotBookSource {
        try Task.checkCancellation()
        let ledger = try await repository(for: book)
        let space = book.spaceID
        let reviews = try SwiftDataLedgerCommandReviewStore(storeURL: book.storeURL(.reviews, in: root), spaceID: space)
        let source =
            cloudAvailable ? try NativePersonalSyncComposition.attachmentSource(spaceID: space, root: root) : nil
        let local = NativeDataLocalInputStores(
            cancellations: SwiftDataReviewedCommandExecutor(ledger: ledger, reviews: reviews),
            overview: try SwiftDataOverviewStore(storeURL: book.storeURL(.overview, in: root), ledger: ledger),
            purchases: try SwiftDataPurchaseDecisionStore(
                storeURL: book.storeURL(.purchases, in: root), spaceID: space, ledger: ledger),
            life: try SwiftDataLifeBookStore(storeURL: book.storeURL(.life, in: root), spaceID: space, ledger: ledger),
            attachments: try SwiftDataAttachmentStore(
                storeURL: book.storeURL(.attachments, in: root), spaceID: space, downloader: source, ledger: ledger))
        return .init(
            spaceID: space, repository: ledger,
            connectors: try SwiftDataConnectorStore(
                storeURL: book.storeURL(.connections, in: root), ledger: ledger, spaceID: space,
                options: .init(clock: Date.init)),
            inputs: .init(
                entry: try SwiftDataEntryDraftStore(storeURL: book.storeURL(.entryDrafts, in: root), spaceID: space),
                planning: try SwiftDataPlanningDraftStore(
                    storeURL: book.storeURL(.planningDrafts, in: root), spaceID: space),
                analysis: try SwiftDataAnalysisHistoryStore(
                    storeURL: book.storeURL(.analysisHistory, in: root), spaceID: space),
                reviews: reviews, local: local))
    }

    @MainActor func dataRestore(
        mayDisclose: @escaping @MainActor () -> Bool,
        onAccepted: @escaping @MainActor (NativeLocalRegistryRead) async -> Void
    ) -> NativeDataRestoreSession {
        let encoder = NativeDataArchiveEncoder()
        let protection = CryptoKitNativeBackupProtection()
        return NativeDataRestoreSession(
            services: .init(
                registry: registry, store: registry,
                preparation: .init(files: NativeLocalBackupFileReader(), encoder: encoder, protection: protection),
                recovery: .init(
                    store: registry, encoding: NativeLocalRestoreIntentCodec(), archives: encoder,
                    backup: protection, protection: CryptoKitRestoreIntentProtection()),
                source: { space in
                    guard let book = try await registry.read().books.first(where: { $0.spaceID == space }) else {
                        throw DomainValidationError.scopeMismatch
                    }
                    return try await repository(for: book).read(spaceID: space)
                }), now: Date.init, mayDisclose: mayDisclose, onAccepted: onAccepted)
    }
}
