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
}

struct NativePersonServices: Sendable {
    let entryDefaults: SwiftDataEntryDefaultsStore
    let appearance: SwiftDataAppearanceStore
    let interface: SwiftDataInterfaceStore
    let currency: SwiftDataCurrencyStore
    let notifications: SwiftDataNotificationStore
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
                    storeURL: selected.activeURL.deletingLastPathComponent().appending(path: "connections.sqlite"),
                    ledger: services.ledger, spaceID: book.spaceID),
                inputs: .init(
                    entry: services.drafts, planning: services.planningDrafts,
                    analysis: services.history, reviews: services.reviews,
                    local: .init(cancellations: cancellations, overview: services.overview)))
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
            restoreIntents: registry, deliveryHistory: deliveries)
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
                return try Self(
                    url: support.appending(path: "NativeUITests/\(identity.uuidString)/ledger.sqlite"),
                    spaceID: SpaceID(identity), deviceID: identity,
                    localOwner: LocalIdentity(
                        id: .init(identifier("native.test-owner.\(identity.uuidString)")),
                        displayName: "Synthetic local owner"), isolatedNamespace: identity)
            }
        #endif
        return try Self(
            url: support.appending(path: "Veyrandi/subscription-source-native/ledger.sqlite"),
            spaceID: SpaceID(identifier("native.subscription-source.personal-space")),
            deviceID: identifier("native.device"),
            localOwner: LocalIdentity(id: .init(identifier("native.local-owner")), displayName: "Personal"),
            isolatedNamespace: nil)
    }

    static func demonstration(beside personal: Self) throws -> Self {
        let key = "native.overview.example." + personal.spaceID.rawValue.uuidString
        let namespace = try identifier(key + ".namespace")
        return try .init(
            url: personal.rootURL.appending(path: "example/ledger.sqlite"),
            spaceID: SpaceID(identifier(key + ".space")), deviceID: identifier(key + ".device"),
            localOwner: LocalIdentity(id: .init(identifier(key + ".owner")), displayName: "Example data"),
            isolatedNamespace: namespace)
    }

    private static func identifier(_ key: String) throws -> UUID {
        if let stored = UserDefaults.standard.string(forKey: key) {
            guard let id = UUID(uuidString: stored) else { throw DomainValidationError.invalidValue("local identity") }
            return id
        }
        let id = UUID()
        UserDefaults.standard.set(id.uuidString, forKey: key)
        return id
    }

    @concurrent
    func personServices() async throws -> NativePersonServices {
        try NativePersonServices(
            entryDefaults: SwiftDataEntryDefaultsStore(
                storeURL: preferenceURL.appending(path: "entry-defaults.sqlite")),
            appearance: SwiftDataAppearanceStore(storeURL: preferenceURL.appending(path: "appearance.sqlite")),
            interface: SwiftDataInterfaceStore(storeURL: preferenceURL.appending(path: "interface.sqlite")),
            currency: SwiftDataCurrencyStore(storeURL: preferenceURL.appending(path: "currency.sqlite")),
            notifications: SwiftDataNotificationStore(storeURL: preferenceURL.appending(path: "notifications.sqlite")))
    }

    @concurrent
    func open() async throws -> NativeLocalServices {
        try FileManager.default.createDirectory(
            at: activeURL.deletingLastPathComponent(), withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        guard selectedBook != nil, FileManager.default.fileExists(atPath: activeURL.path) else {
            throw DomainValidationError.conflict
        }
        let ledger = try SwiftDataLedgerRepository(
            storeURL: activeURL, spaceID: activeSpaceID, localOwner: localOwner)
        let source = try await ledger.read(spaceID: activeSpaceID)
        guard source.basis.storeID == selectedBook?.storeID else { throw DomainValidationError.conflict }
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: activeURL.deletingLastPathComponent().appending(path: "ledger-reviews.sqlite"),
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
                storeURL: activeURL.deletingLastPathComponent().appending(path: "basis-entry-drafts.sqlite"),
                spaceID: activeSpaceID
            ),
            history: SwiftDataAnalysisHistoryStore(
                storeURL: activeURL.deletingLastPathComponent().appending(path: "analysis-history.sqlite"),
                spaceID: activeSpaceID),
            reviews: reviews,
            planningDrafts: SwiftDataPlanningDraftStore(
                storeURL: activeURL.deletingLastPathComponent().appending(path: "planning-drafts.sqlite"),
                spaceID: activeSpaceID), executor: executor,
            overview: SwiftDataOverviewStore(
                storeURL: activeURL.deletingLastPathComponent().appending(path: "overview.sqlite"))
        )
    }

}
