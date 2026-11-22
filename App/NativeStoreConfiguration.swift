import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeLocalServices: Sendable {
    let ledger: SwiftDataLedgerRepository
    let drafts: SwiftDataEntryDraftStore
    let history: SwiftDataAnalysisHistoryStore
    let reviews: SwiftDataLedgerCommandReviewStore
    let planningDrafts: SwiftDataPlanningDraftStore
    let executor: any NativeReviewedCommandExecutor
    let overview: SwiftDataOverviewStore
    let purchases: SwiftDataPurchaseDecisionStore
    let life: SwiftDataLifeBookStore
    /// Nil when the attachment store cannot open. It holds no financial data, so the book still opens.
    let attachments: SwiftDataAttachmentStore?
}

struct NativePersonServices: Sendable {
    let entryDefaults: SwiftDataEntryDefaultsStore
    let appearance: SwiftDataAppearanceStore
    let interface: SwiftDataInterfaceStore
    let currency: SwiftDataCurrencyStore
    let notifications: SwiftDataNotificationStore
    /// AI route, model choices, and model lists. AI keys stay in the Keychain.
    let aiPreferences: SwiftDataAIPreferencesStore
    /// Statistics sources, the private income profile, and saved facts. Local only.
    let statistics: SwiftDataStatisticsStore
}

struct NativeStoreConfiguration: Sendable {
    let url: URL
    let spaceID: SpaceID
    let deviceID: UUID
    let localOwner: LocalIdentity
    let isolatedNamespace: UUID?
    var selectedBook: NativeLocalBook?
    var activeSpaceID: SpaceID { selectedBook?.spaceID ?? spaceID }
    var rootURL: URL { url.deletingLastPathComponent() }
    var preferenceURL: URL {
        isolatedNamespace == nil ? rootURL.deletingLastPathComponent() : rootURL
    }
    var activeURL: URL { selectedBook?.ledgerURL(in: rootURL) ?? url }

    @concurrent
    func registry() async throws -> SwiftDataLocalDataRegistry {
        try FileManager.default.createDirectory(
            at: rootURL, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        return try SwiftDataLocalDataRegistry(
            rootURL: rootURL, currentLedgerURL: url, currentSpaceID: spaceID, owner: localOwner)
    }

    func deliveryStore() throws -> SwiftDataDeferredDeliveryStore {
        SwiftDataDeferredDeliveryStore(
            rootURL: rootURL, owner: localOwner,
            protection: CryptoKitDataOperationalProtection(keys: try NativeDataOperationalKeychain()))
    }

    @concurrent
    func dataCapture(
        registry: SwiftDataLocalDataRegistry, books: [NativeLocalBook], preferences: NativePersonServices,
        deliveries: SwiftDataDeferredDeliveryStore
    ) async throws -> (resolver: NativeDataSnapshotSourceResolver, service: NativeDataSnapshotService) {
        let resolver = try NativeDataSnapshotSourceResolver(books: books) { book in
            try Task.checkCancellation()
            var selected = self
            selected.selectedBook = book
            let services = try await selected.open()
            let cancellations = SwiftDataReviewedCommandExecutor(
                ledger: services.ledger, reviews: services.reviews)
            return .init(
                spaceID: book.spaceID, repository: services.ledger,
                connectors: try SwiftDataConnectorStore(
                    storeURL: book.storeURL(.connections, in: rootURL),
                    ledger: services.ledger, spaceID: book.spaceID),
                inputs: .init(
                    entry: services.drafts, planning: services.planningDrafts,
                    analysis: services.history, reviews: services.reviews,
                    local: .init(
                        cancellations: cancellations, overview: services.overview, purchases: services.purchases,
                        life: services.life,
                        // A store that cannot open stops the capture. A backup never drops attachments in silence.
                        attachments: try SwiftDataAttachmentStore(
                            storeURL: book.storeURL(.attachments, in: rootURL), spaceID: book.spaceID))))
        }
        let service = NativeDataSnapshotService(
            registry: registry, source: { try await resolver.source(spaceID: $0) },
            preferences: .init(
                entry: preferences.entryDefaults, currency: preferences.currency,
                notifications: preferences.notifications,
                presentation: .init(
                    appearance: preferences.appearance, interface: preferences.interface,
                    authenticationPreference: {
                        await NativeLockComposition.storedAuthenticationEnabled(namespace: isolatedNamespace)
                    })),
            restoreIntents: registry, deliveryHistory: deliveries, access: NativeSpaceAccessDisk(root: rootURL))
        return (resolver, service)
    }

    static func current() throws -> Self {
        let support = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        #if DEBUG
            let args = ProcessInfo.processInfo.arguments
            if let index = args.firstIndex(of: "-native-test-store") {
                guard args.indices.contains(index + 1), let identity = UUID(uuidString: args[index + 1]) else {
                    throw DomainValidationError.invalidValue("test store identity")
                }
                let root = support.appending(path: "NativeUITests/\(identity.uuidString)", directoryHint: .isDirectory)
                return try Self(
                    url: root.appending(path: NativeLocalBookStore.ledger.rawValue),
                    spaceID: SpaceID(identity), deviceID: identity,
                    localOwner: LocalIdentity(
                        id: .init(NativeLocalStoreIdentity.loadOrCreate(root: root).ownerID),
                        displayName: "Synthetic local owner"), isolatedNamespace: identity)
            }
        #endif
        return try stored(
            root: support.appending(path: "Veyrandi/local", directoryHint: .isDirectory), ownerName: "Personal",
            isolated: false)
    }

    static func demonstration(beside personal: Self) throws -> Self {
        try stored(root: demonstrationRoot(beside: personal), ownerName: "Example data", isolated: true)
    }

    /// Deletes the whole example space. The next `demonstration(beside:)` creates a new identity.
    @concurrent
    static func discardDemonstration(beside personal: Self) async throws {
        let root = demonstrationRoot(beside: personal)
        guard FileManager.default.fileExists(atPath: root.path) else { return }
        try FileManager.default.removeItem(at: root)
    }

    private static func demonstrationRoot(beside personal: Self) -> URL {
        personal.rootURL.appending(path: "example", directoryHint: .isDirectory)
    }

    /// Identifiers live beside the stores they name, never in UserDefaults alone.
    private static func stored(root: URL, ownerName: String, isolated: Bool) throws -> Self {
        let identity = try NativeLocalStoreIdentity.loadOrCreate(root: root)
        return try .init(
            url: root.appending(path: NativeLocalBookStore.ledger.rawValue), spaceID: SpaceID(identity.spaceID),
            deviceID: identity.deviceID,
            localOwner: LocalIdentity(id: .init(identity.ownerID), displayName: ownerName),
            isolatedNamespace: isolated ? identity.spaceID : nil)
    }

    @concurrent
    func personServices() async throws -> NativePersonServices {
        try NativePersonServices(
            entryDefaults: SwiftDataEntryDefaultsStore(
                storeURL: preferenceURL.appending(path: "entry-defaults.sqlite")),
            appearance: SwiftDataAppearanceStore(storeURL: preferenceURL.appending(path: "appearance.sqlite")),
            interface: SwiftDataInterfaceStore(storeURL: preferenceURL.appending(path: "interface.sqlite")),
            currency: SwiftDataCurrencyStore(storeURL: preferenceURL.appending(path: "currency.sqlite")),
            notifications: SwiftDataNotificationStore(storeURL: preferenceURL.appending(path: "notifications.sqlite")),
            aiPreferences: SwiftDataAIPreferencesStore(storeURL: preferenceURL.appending(path: "ai.sqlite")),
            statistics: SwiftDataStatisticsStore(storeURL: preferenceURL.appending(path: "statistics.sqlite")))
    }

    @concurrent
    func open() async throws -> NativeLocalServices {
        try FileManager.default.createDirectory(
            at: activeURL.deletingLastPathComponent(), withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        guard let book = selectedBook, FileManager.default.fileExists(atPath: activeURL.path) else {
            throw DomainValidationError.conflict
        }
        let ledger = try SwiftDataLedgerRepository(
            storeURL: activeURL, spaceID: activeSpaceID, localOwner: localOwner,
            access: NativeSpaceAccessDisk(root: rootURL))
        let source = try await ledger.read(spaceID: activeSpaceID)
        guard source.basis.storeID == selectedBook?.storeID else { throw DomainValidationError.conflict }
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: book.storeURL(.reviews, in: rootURL),
            spaceID: activeSpaceID)
        var executor: any NativeReviewedCommandExecutor = SwiftDataReviewedCommandExecutor(
            ledger: ledger, reviews: reviews)
        #if DEBUG
            let failureRequested = ProcessInfo.processInfo.arguments.contains("-native-test-review-save-failure")
            if isolatedNamespace != nil, failureRequested {
                executor = NativeReviewTestingExecutor(
                    writable: ledger, reviews: reviews, url: activeURL, spaceID: activeSpaceID, owner: localOwner)
            }
        #endif
        return try NativeLocalServices(
            ledger: ledger,
            drafts: SwiftDataEntryDraftStore(
                storeURL: book.storeURL(.entryDrafts, in: rootURL),
                spaceID: activeSpaceID
            ),
            history: SwiftDataAnalysisHistoryStore(
                storeURL: book.storeURL(.analysisHistory, in: rootURL),
                spaceID: activeSpaceID),
            reviews: reviews,
            planningDrafts: SwiftDataPlanningDraftStore(
                storeURL: book.storeURL(.planningDrafts, in: rootURL),
                spaceID: activeSpaceID), executor: executor,
            overview: SwiftDataOverviewStore(
                storeURL: book.storeURL(.overview, in: rootURL)),
            purchases: SwiftDataPurchaseDecisionStore(
                storeURL: book.storeURL(.purchases, in: rootURL), spaceID: activeSpaceID),
            life: SwiftDataLifeBookStore(storeURL: book.storeURL(.life, in: rootURL), spaceID: activeSpaceID),
            // A store that cannot open leaves records usable; the record page says that attachments are unavailable.
            attachments: try? SwiftDataAttachmentStore(
                storeURL: book.storeURL(.attachments, in: rootURL), spaceID: activeSpaceID)
        )
    }

}
