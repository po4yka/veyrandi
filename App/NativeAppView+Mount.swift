import UIKit
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

extension NativeAppView {
    var mayDisclose: Bool {
        lock.isSceneActive && protectedDataAvailable && UIApplication.shared.applicationState == .active
            && !lock.shouldCover && UIApplication.shared.isProtectedDataAvailable
    }

    func mount(
        _ value: NativeLocalRegistryRead, registry: SwiftDataLocalDataRegistry,
        configuration: NativeStoreConfiguration
    ) async throws {
        let preferences = try await configuration.personServices()
        await configure(preferences, namespace: configuration.isolatedNamespace)
        dataExport = nil
        try configureRestore(registry: registry, configuration: configuration)
        deviceServices.provideBackups(configuration, isExample: demoAction != nil)
        let deliveries = try await NativeStoreLog.step("deferred deliveries") { try configuration.deliveryStore() }
        configureDeletion(
            registry: registry, configuration: configuration, deliveries: deliveries,
            aiPreferences: preferences.aiPreferences)
        guard let book = value.books.first(where: { $0.spaceID == value.selectedSpaceID }) else {
            guard value.books.isEmpty, value.selectedSpaceID == nil else {
                NativeStoreLog.failure("store local-registry.sqlite selection", DomainValidationError.conflict)
                throw DomainValidationError.conflict
            }
            emptyLocalRegistry = true
            await loadLocalBooks(registry: registry, ledger: nil, configuration: configuration)
            return
        }
        var selected = configuration
        selected.selectedBook = book
        let syncs = NativeBackgroundSync.Signal.shared.changed
        let repository = try await selected.open()
        try Task.checkCancellation()
        try await recheck(value, registry: registry)
        let locale = interface?.value?.displayLocale(overriding: systemLocale) ?? systemLocale.withFinancialMonths
        let acceptedSpace = try ShellSpace.accepted(registry: value, source: repository.opened, locale: locale)
        try await configureData(
            value, registry: registry, configuration: configuration, preferences: preferences, deliveries: deliveries)
        try Task.checkCancellation()
        let assistant = try NativeAIComposition.stack(
            preferences: preferences.aiPreferences, ledger: repository, keyNamespace: configuration.isolatedNamespace)
        let mounted = try mountedSessions(repository, preferences, registry, (configuration, selected), book.name)
        aiSettings = assistant.settings; attachments = repository.attachments
        attachmentsUnavailable = repository.attachments == nil
        capture = assistant.capture; analysis = assistant.analysis
        overview = await NativeMountComposition.overviewSession(
            store: repository.overview, read: repository.opened, namespace: selected.isolatedNamespace)
        purchases = await NativePurchaseComposition.session(
            repository.purchases, in: selected, locale: locale, isExample: demoAction != nil)
        life = await NativeLifeComposition.session(repository.life, locale: locale, isExample: demoAction != nil)
        ownLife = await NativeLifeComposition.own(book, in: value.books, active: life, root: configuration.rootURL)
        await mounted.ledger?.load(repository.opened)
        ledger = mounted.ledger; sync = mounted.sync; sharing = mounted.sharing; emptyLocalRegistry = false
        deviceServices.start(configuration, isExample: demoAction != nil)
        otherSpaces = .init(registry: registry, configuration: configuration, mounted: book.spaceID)
        let selection = mounted.ledger?.book?.accounts.isEmpty == false ? shell.selection : .overview
        shell = .init(space: acceptedSpace, now: .now, selection: selection, amountsHidden: shell.amountsHidden)
        NativeDisplayUnitPreference.attach(to: shell, namespace: configuration.isolatedNamespace)
        if NativeBackgroundSync.Signal.shared.changed != syncs { await ledger?.load() }
        await loadLocalBooks(registry: registry, ledger: ledger, configuration: configuration)
    }

    private func recheck(_ value: NativeLocalRegistryRead, registry: SwiftDataLocalDataRegistry) async throws {
        try await NativeStoreLog.step("local-registry.sqlite recheck") {
            guard try await registry.read() == value else { throw DomainValidationError.conflict }
        }
    }

    private func mountedSessions(
        _ repository: NativeLocalServices, _ preferences: NativePersonServices, _ registry: SwiftDataLocalDataRegistry,
        _ configurations: (base: NativeStoreConfiguration, selected: NativeStoreConfiguration), _ bookName: String
    ) throws -> (ledger: NativeLedgerSession?, sync: NativeSyncSession?, sharing: NativeSharingSession?) {
        let configuration = configurations.base
        let ledger = NativeLedgerComposition.session(
            repository, preferences: preferences, configuration: configurations.selected)
        let sync = try NativeSyncComposition.session((ledger, repository), registry, configurations, demoAction) {
            await select($0, registry: registry, configuration: configuration)
        }
        let sharing = NativeSyncComposition.sharingSession(registry, configurations, bookName: bookName, demoAction) {
            await select($0, registry: registry, configuration: configuration)
        }
        return (ledger, sync, sharing)
    }

    private func loadLocalBooks(
        registry: SwiftDataLocalDataRegistry, ledger: NativeLedgerSession?, configuration: NativeStoreConfiguration
    ) async {
        localBooks = NativeLocalBooksSession(registry: registry, ledger: ledger, now: Date.init) {
            await select($0, registry: registry, configuration: configuration)
        }
        await localBooks?.load()
    }

    private func configureData(
        _ value: NativeLocalRegistryRead, registry: SwiftDataLocalDataRegistry,
        configuration: NativeStoreConfiguration, preferences: NativePersonServices,
        deliveries: SwiftDataDeferredDeliveryStore
    ) async throws {
        let capture = try await NativeStoreLog.step("data capture") {
            try await configuration.dataCapture(
                registry: registry, books: value.books, preferences: preferences, deliveries: deliveries)
        }
        dataExport = NativeDataExportSession(
            registry: registry, access: NativeSpaceAccessDisk(root: configuration.rootURL),
            source: { try await capture.resolver.source(spaceID: $0) },
            services: NativeLedgerComposition.exportServices(deliveries: deliveries),
            capture: { try await capture.service.capture(spaceIDs: $0, at: $1, format: $2) },
            now: Date.init, mayDisclose: { mayDisclose })
    }

    func select(
        _ value: NativeLocalRegistryRead, registry: SwiftDataLocalDataRegistry,
        configuration: NativeStoreConfiguration
    ) async {
        while opening, !leavingExample { try? await Task.sleep(for: .milliseconds(50)) }
        guard !leavingExample else { return }
        opening = true
        defer { opening = false }
        shellMount += 1; shell.selection = .overview
        ledger = nil; analysis = nil; aiSettings = nil; attachments = nil; attachmentsUnavailable = false
        localBooks = nil; dataExport = nil; dataRestore = nil; overview = nil
        purchases = nil; sync = nil; sharing = nil; life = nil; ownLife = nil
        overviewSnapshots.publish(nil)
        emptyLocalRegistry = false
        failed = false
        do {
            guard try await registry.read() == value else { throw DomainValidationError.conflict }
            try await mount(value, registry: registry, configuration: configuration)
        } catch {
            NativeStoreLog.failure("book switch", error)
            dataRestore?.selectedBookFailed = true
            failed = true
        }
    }
}
