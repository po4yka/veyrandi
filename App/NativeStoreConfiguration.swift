import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeLocalServices: Sendable {
    let ledger: SwiftDataLedgerRepository
    let opened: FinancialEngineRead
    let drafts: SwiftDataEntryDraftStore
    let history: SwiftDataAnalysisHistoryStore
    let reviews: SwiftDataLedgerCommandReviewStore
    let planningDrafts: SwiftDataPlanningDraftStore
    let executor: any NativeReviewedCommandExecutor
    let overview: SwiftDataOverviewStore
    let purchases: SwiftDataPurchaseDecisionStore
    let life: SwiftDataLifeBookStore
    let attachments: SwiftDataAttachmentStore?
}

struct NativePersonServices: Sendable {
    let entryDefaults: SwiftDataEntryDefaultsStore
    let appearance: SwiftDataAppearanceStore
    let interface: SwiftDataInterfaceStore
    let currency: SwiftDataCurrencyStore
    let notifications: SwiftDataNotificationStore
    let aiPreferences: SwiftDataAIPreferencesStore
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

}

extension NativeStoreConfiguration {
    @concurrent
    func registry(readOnly: Bool = false) async throws -> SwiftDataLocalDataRegistry {
        if !readOnly {
            try FileManager.default.createDirectory(
                at: rootURL, withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        }
        return try await NativeStoreLog.step("local-registry.sqlite") {
            try SwiftDataLocalDataRegistry(
                rootURL: rootURL, currentLedgerURL: url, currentSpaceID: spaceID, owner: localOwner,
                storageAllowsSave: !readOnly)
        }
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
                    ledger: services.ledger, spaceID: book.spaceID, options: .init(clock: Date.init)),
                inputs: .init(
                    entry: services.drafts, planning: services.planningDrafts,
                    analysis: services.history, reviews: services.reviews,
                    local: .init(
                        cancellations: cancellations, overview: services.overview, purchases: services.purchases,
                        life: services.life,
                        attachments: try SwiftDataAttachmentStore(
                            storeURL: book.storeURL(.attachments, in: rootURL), spaceID: book.spaceID,
                            downloader: try NativePersonalSyncComposition.attachmentSource(
                                spaceID: book.spaceID, root: rootURL), ledger: services.ledger))))
        }
        let service = NativeDataSnapshotService(
            registry: registry, source: { try await resolver.source(spaceID: $0) },
            preferences: .init(
                entry: preferences.entryDefaults, currency: preferences.currency,
                notifications: preferences.notifications,
                presentation: .init(
                    appearance: preferences.appearance, interface: preferences.interface,
                    authenticationPreference: {
                        NativeLockComposition.storedAuthenticationEnabled(namespace: isolatedNamespace)
                    })),
            restoreIntents: registry, deliveryHistory: deliveries, access: NativeSpaceAccessDisk(root: rootURL))
        return (resolver, service)
    }

    static func current(readOnly: Bool = false) throws -> Self {
        let support = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: !readOnly)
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
                        id: .init(
                            NativeLocalStoreIdentity.loadOrCreate(root: root, createIfMissing: !readOnly).ownerID),
                        displayName: "Synthetic local owner"), isolatedNamespace: identity)
            }
        #endif
        return try stored(
            root: support.appending(path: "Veyrandi/local", directoryHint: .isDirectory), ownerName: "Personal",
            isolated: false, createIfMissing: !readOnly)
    }

    static func demonstration(beside personal: Self) throws -> Self {
        try stored(root: demonstrationRoot(beside: personal), ownerName: "Example data", isolated: true)
    }

    @concurrent
    static func discardDemonstration(beside personal: Self) async throws {
        let root = demonstrationRoot(beside: personal)
        guard FileManager.default.fileExists(atPath: root.path) else { return }
        let example = try demonstration(beside: personal)
        let keys = NativeAIKeychain(namespace: example.isolatedNamespace) { _ in nil }
        for provider in NativeAIProvider.allCases {
            for handle in try await keys.handles(for: provider) {
                try await keys.remove(for: provider, handle: handle)
            }
        }
        try FileManager.default.removeItem(at: root)
    }

    private static func demonstrationRoot(beside personal: Self) -> URL {
        personal.rootURL.appending(path: "example", directoryHint: .isDirectory)
    }

    private static func stored(root: URL, ownerName: String, isolated: Bool, createIfMissing: Bool = true) throws
        -> Self
    {
        let identity = try NativeLocalStoreIdentity.loadOrCreate(root: root, createIfMissing: createIfMissing)
        return try .init(
            url: root.appending(path: NativeLocalBookStore.ledger.rawValue), spaceID: SpaceID(identity.spaceID),
            deviceID: identity.deviceID,
            localOwner: LocalIdentity(id: .init(identity.ownerID), displayName: ownerName),
            isolatedNamespace: isolated ? identity.spaceID : nil)
    }

    @concurrent
    func personServices() async throws -> NativePersonServices {
        func store<T>(_ file: String, _ make: (URL) throws -> T) async throws -> T {
            try await NativeStoreLog.step(file) { try make(preferenceURL.appending(path: file)) }
        }
        return NativePersonServices(
            entryDefaults: try await store("entry-defaults.sqlite") { try SwiftDataEntryDefaultsStore(storeURL: $0) },
            appearance: try await store("appearance.sqlite") { try SwiftDataAppearanceStore(storeURL: $0) },
            interface: try await store("interface.sqlite") { try SwiftDataInterfaceStore(storeURL: $0) },
            currency: try await store("currency.sqlite") { try SwiftDataCurrencyStore(storeURL: $0) },
            notifications: try await store("notifications.sqlite") { try SwiftDataNotificationStore(storeURL: $0) },
            aiPreferences: SwiftDataAIPreferencesStore(storeURL: preferenceURL.appending(path: "ai.sqlite")),
            statistics: try await store("statistics.sqlite") { try SwiftDataStatisticsStore(storeURL: $0) })
    }

}

extension NativeStoreConfiguration {
    @concurrent
    func open() async throws -> NativeLocalServices {
        try FileManager.default.createDirectory(
            at: activeURL.deletingLastPathComponent(), withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        let ledgerFile = activeURL.lastPathComponent
        let book = try await NativeStoreLog.step(ledgerFile) {
            guard let book = selectedBook, FileManager.default.fileExists(atPath: activeURL.path) else {
                throw DomainValidationError.conflict
            }
            return book
        }
        func store<T>(_ kind: NativeLocalBookStore, _ make: (URL) throws -> T) async throws -> T {
            let url = book.storeURL(kind, in: rootURL)
            return try await NativeStoreLog.step(url.lastPathComponent) { try make(url) }
        }
        let (ledger, opened) = try await openLedger(for: book)
        let reviews = try await store(.reviews) {
            try SwiftDataLedgerCommandReviewStore(storeURL: $0, spaceID: activeSpaceID)
        }
        let executor = reviewedExecutor(ledger: ledger, reviews: reviews)
        let attachments: SwiftDataAttachmentStore?
        do {
            attachments = try SwiftDataAttachmentStore(
                storeURL: book.storeURL(.attachments, in: rootURL), spaceID: activeSpaceID,
                downloader: try NativePersonalSyncComposition.attachmentSource(spaceID: activeSpaceID, root: rootURL),
                ledger: ledger)
        } catch {
            NativeStoreLog.failure("store attachments", error)
            attachments = nil
        }
        return NativeLocalServices(
            ledger: ledger, opened: opened,
            drafts: try await store(.entryDrafts) {
                try SwiftDataEntryDraftStore(storeURL: $0, spaceID: activeSpaceID)
            },
            history: try await store(.analysisHistory) {
                try SwiftDataAnalysisHistoryStore(storeURL: $0, spaceID: activeSpaceID)
            },
            reviews: reviews,
            planningDrafts: try await store(.planningDrafts) {
                try SwiftDataPlanningDraftStore(storeURL: $0, spaceID: activeSpaceID)
            }, executor: executor,
            overview: try await store(.overview) { try SwiftDataOverviewStore(storeURL: $0, ledger: ledger) },
            purchases: try await store(.purchases) {
                try SwiftDataPurchaseDecisionStore(storeURL: $0, spaceID: activeSpaceID, ledger: ledger)
            },
            life: try await store(.life) {
                try SwiftDataLifeBookStore(storeURL: $0, spaceID: activeSpaceID, ledger: ledger)
            },
            attachments: attachments
        )
    }

    @concurrent
    func openOverview() async throws -> (ledger: SwiftDataLedgerRepository, overview: SwiftDataOverviewStore) {
        guard let book = selectedBook, FileManager.default.fileExists(atPath: activeURL.path) else {
            throw DomainValidationError.conflict
        }
        let ledger = try await openLedger(for: book).ledger
        let url = book.storeURL(.overview, in: rootURL)
        let overview = try await NativeStoreLog.step("overview.sqlite") {
            try SwiftDataOverviewStore(storeURL: url, ledger: ledger)
        }
        return (ledger, overview)
    }

    private func openLedger(
        for book: NativeLocalBook
    ) async throws -> (ledger: SwiftDataLedgerRepository, opened: FinancialEngineRead) {
        try await NativeStoreLog.step(activeURL.lastPathComponent) {
            let ledger = try SwiftDataLedgerRepository(
                storeURL: activeURL, spaceID: activeSpaceID, localOwner: localOwner,
                access: NativeSpaceAccessDisk(root: rootURL), attachmentsURL: book.storeURL(.attachments, in: rootURL),
                syncRoot: rootURL, clock: Date.init)
            let source = try await ledger.read(spaceID: activeSpaceID)
            guard source.basis.storeID == book.storeID else { throw DomainValidationError.conflict }
            if case .restored = book.location, !source.ledger.execution.purgedEventIDs.isEmpty {
                _ = try await registry().importedSources(spaceID: book.spaceID)
            }
            return (ledger, source)
        }
    }

    private func reviewedExecutor(
        ledger: SwiftDataLedgerRepository, reviews: SwiftDataLedgerCommandReviewStore
    ) -> any NativeReviewedCommandExecutor {
        var executor: any NativeReviewedCommandExecutor = SwiftDataReviewedCommandExecutor(
            ledger: ledger, reviews: reviews)
        #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            let refusesFirstAccount = arguments.contains("-native-test-first-save-failure")
            let failsOnce = arguments.contains("-native-test-review-save-failure-once")
            let failsAlways = arguments.contains("-native-test-review-save-failure")
            if isolatedNamespace != nil, refusesFirstAccount || failsOnce || failsAlways {
                executor = NativeReviewTestingExecutor(
                    writable: ledger, reviews: reviews, url: activeURL, spaceID: activeSpaceID, owner: localOwner,
                    refusesFirstAccount: refusesFirstAccount, failsOnce: failsOnce)
            }
        #endif
        return executor
    }

}
