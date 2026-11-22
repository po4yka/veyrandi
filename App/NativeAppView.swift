import Foundation
import OSLog
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

/// Composes concrete local services. No view constructs a database or provider client.
@MainActor
struct NativeAppView: View {
    private let configurationOverride: NativeStoreConfiguration?
    private let demoAction: (() async throws -> Void)?
    /// Replaces a failed example with a fresh one; nil outside the example.
    private let resetExample: (() async -> Void)?
    init(
        configuration: NativeStoreConfiguration? = nil, demoAction: (() async throws -> Void)? = nil,
        resetExample: (() async -> Void)? = nil
    ) {
        configurationOverride = configuration; self.demoAction = demoAction; self.resetExample = resetExample
        _lock = State(initialValue: NativeLockComposition.session(namespace: configuration?.isolatedNamespace))
    }

    @State private var shell = ShellState(space: .personal(locale: .current))
    @State private var ledger: NativeLedgerSession?
    @State private var appearance: NativeAppearanceSession?
    @State private var interface: NativeInterfaceSession?
    @State private var currencySettings: NativeCurrencySession?
    @State private var statistics: NativeStatisticsSession?
    @State private var analysis: NativeAnalysisSession?
    @State private var capture = NativeCaptureComposition.services()
    @State private var aiSettings: NativeAISettingsSession?
    @State private var attachments: SwiftDataAttachmentStore?
    @State private var attachmentsUnavailable = false
    @State private var notifications: NativeNotificationSession?
    @State private var notificationNamespace: UUID?
    @State private var exampleNotifications: [NativeNotificationSession] = []
    @State private var leavingExample = false; @State private var exitFailed = false
    @State private var localBooks: NativeLocalBooksSession?; @State private var otherSpaces: SystemSurfaceOtherSpaces?
    @State private var dataExport: NativeDataExportSession?
    @State private var dataRestore: NativeDataRestoreSession?
    @State private var dataDeletion: NativeDataDeletionSession?
    @State private var overview: NativeOverviewContentSession?
    @State private var purchases: NativePurchaseSession?; @State private var sync: NativeSyncSession?
    @State private var sharing: NativeSharingSession?
    @State private var life: NativeLifeSession?
    @State private var access: NativeAccessSession?
    @State private var deviceServices = NativeDeviceServices()
    @State private var overviewSnapshots = NativeOverviewSnapshotSession()
    @State private var emptyLocalRegistry = false
    @Environment(\.locale) private var systemLocale
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.nativeOverviewReferenceDate) private var inheritedReferenceDate
    @Environment(\.nativeOverviewValuationInstant) private var inheritedValuationInstant
    @State private var failed = false
    @State private var opening = false
    @State private var lock: AppLockSession
    @State private var protectedDataAvailable = UIApplication.shared.isProtectedDataAvailable

    private var usesExampleReference: Bool {
        configurationOverride.map { ledger?.spaceID == $0.spaceID } ?? false
    }

    var body: some View {
        Group {
            if let dataDeletion, dataDeletion.unknown || dataDeletion.hasUnacknowledgedResult {
                NativeDataDeletionResult(session: dataDeletion)
            } else if let ledger {
                AppShell(state: shell, ledger: ledger).id(ledger.spaceID)
            } else if emptyLocalRegistry, let localBooks {
                NativeEmptyLocalBooks(session: localBooks)
            } else if failed {
                ContentUnavailableView {
                    Label {
                        if demoAction != nil {
                            Text(
                                "The example could not be opened. Your data is kept.",
                                bundle: VeyrandiTypography.localizationBundle)
                        } else {
                            Text("Your records could not be opened.", bundle: VeyrandiTypography.localizationBundle)
                        }
                    } icon: {
                        Image(systemName: "exclamationmark.circle")
                    }
                } actions: {
                    if resetExample != nil {
                        Button(action: requestExampleReset) {
                            Text("Reset example", bundle: VeyrandiTypography.localizationBundle)
                        }
                        .accessibilityIdentifier("native.example.reset")
                        .disabled(opening || leavingExample)
                    } else {
                        Button {
                            Task { await open() }
                        } label: {
                            Text("Retry", bundle: VeyrandiTypography.localizationBundle)
                        }
                        .disabled(opening)
                    }
                }
            } else {
                ProgressView()
            }
        }
        .disabled(leavingExample)
        .environment(\.nativeOverviewReferenceDate, usesExampleReference ? inheritedReferenceDate : nil)
        .environment(\.nativeOverviewValuationInstant, usesExampleReference ? inheritedValuationInstant : nil)
        .environment(\.nativeRootHeader, demoAction.map { _ in AnyView(exampleBanner) })
        // Root lists show the header; empty, failed, and deletion states need their own way out of the example.
        .safeAreaInset(edge: .top, spacing: 0) {
            if ledger?.book?.accounts.isEmpty != false, demoAction != nil { exampleBanner }
        }
        .alert(
            Text("The change could not be saved. Try again.", bundle: VeyrandiTypography.localizationBundle),
            isPresented: $exitFailed
        ) {
            Button(action: leaveExample) { Text("Retry", bundle: VeyrandiTypography.localizationBundle) }
            Button(role: .cancel) {
            } label: {
                Text("Cancel", bundle: VeyrandiTypography.localizationBundle)
            }
        }
        .privacyCover(state: shell)
        .nativeWhatsNew(shell: shell, lock: lock, namespace: configurationOverride?.isolatedNamespace)
        .applicationLock(lock)
        .nativeAppearance(appearance)
        .nativeInterface(interface)
        .nativeCurrency(currencySettings).nativeStatistics(statistics)
        .nativeSync(sync, generation: ledger?.book?.generation.rawValue)
        .nativeBackgroundSyncReload(ledger: ledger, sync: sync)
        .nativeSharing(sharing, syncedAt: sync?.status.lastSync, syncFailure: sync?.failure)
        .nativeAnalysis(analysis)
        .nativeCapture(capture)
        .nativeAISettings(aiSettings)
        .nativeAttachments(attachments, unavailable: attachmentsUnavailable)
        .nativeNotifications(notifications)
        .nativeLocalBooks(localBooks)
        .nativeDataExport(dataExport)
        .nativeDataRestore(dataRestore)
        .nativeDataDeletion(dataDeletion)
        .nativeOverviewContent(overview)
        .environment(\.nativeNotificationInbox, UserNotificationsInbox())
        .nativePurchases(purchases)
        .nativeLife(life)
        .nativeAccess(access).nativeDeviceServices(deviceServices, ledger: ledger, shell: shell)
        .nativePurchaseReminders(ledger: ledger, purchases: purchases)
        .nativeWarrantyReminders(life)
        .nativeOverviewSnapshots(overviewSnapshots)
        .systemSurfaces(
            .init(
                shell: shell, ledger: ledger, currency: currencySettings, overview: overview,
                notifications: notifications, lock: lock,
                locale: interface?.value?.displayLocale(overriding: systemLocale) ?? systemLocale,
                namespace: configurationOverride?.isolatedNamespace, example: demoAction != nil,
                palette: appearance?.value.palette ?? .slate, localBooks: localBooks, otherSpaces: otherSpaces)
        )
        .onChange(of: dataDeletion?.unknown) { _, unknown in
            if unknown == true { invalidateFinancialMount() }
        }
        .onChange(of: interface?.value) {
            shell.refreshSpace(
                locale: interface?.value?.displayLocale(overriding: systemLocale) ?? systemLocale)
        }
        .onChange(of: shell.sheet) { previous, current in
            if previous == .settings, current == nil, let dataRestore, dataRestore.accepted != nil {
                Task { await dataRestore.openAccepted() }
            }
        }
        .onChange(of: lock.shouldCover) { _, covered in
            if !covered, shell.sheet == nil, let dataRestore, dataRestore.accepted != nil {
                Task { await dataRestore.openAccepted() }
            }
        }
        .onChange(of: lock.preference) {
            NativeLockComposition.persist(lock.preference, namespace: configurationOverride?.isolatedNamespace)
        }
        .onChange(of: lock.hidesInAppSwitcher) {
            NativeLockComposition.persist(
                hidesInAppSwitcher: lock.hidesInAppSwitcher, namespace: configurationOverride?.isolatedNamespace)
        }
        .onReceive(protectionUnavailable) { _ in protectedDataAvailable = false }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            Task { await followDeviceTimeZone() }
        }
        // A change that arrived while notification settings were busy is retried on the next activation.
        .onChange(of: scenePhase) {
            guard scenePhase == .active else { return }
            Task {
                await followDeviceTimeZone()
                await purchases?.receiveWalletPayments()
            }
        }
        .onReceive(protectionAvailable) { _ in
            protectedDataAvailable = UIApplication.shared.isProtectedDataAvailable
        }
        .task {
            if ledger == nil, dataDeletion?.unknown != true, dataDeletion?.hasUnacknowledgedResult != true {
                await open()
            }
        }
    }

}

extension NativeAppView {
    private var exampleBanner: some View {
        NativeOverviewDemoBanner(action: leaveExample, disabled: opening || leavingExample)
    }

    private func leaveExample() {
        guard let demoAction, !opening, !leavingExample else { return }
        leavingExample = true
        Task {
            do {
                for session in exampleNotifications {
                    guard await session.retire() else {
                        throw DomainValidationError.invalidState("example notification cleanup failed")
                    }
                }
                try await demoAction()
                // Keep old mount callbacks disabled after this view has handed off to personal recording.
            } catch {
                NativeStoreLog.failure("example exit", error)
                leavingExample = false; exitFailed = true
            }
        }
    }

    /// The failed mount may already run example reminders; retire them before the example is deleted.
    private func requestExampleReset() {
        guard let resetExample, !opening, !leavingExample else { return }
        leavingExample = true
        Task {
            defer { leavingExample = false }
            for session in exampleNotifications {
                guard await session.retire() else {
                    NativeStoreLog.failure("example reset", DomainValidationError.invalidState("notification cleanup"))
                    return
                }
            }
            await resetExample()
        }
    }

    private var mayDisclose: Bool {
        lock.isSceneActive && protectedDataAvailable && UIApplication.shared.applicationState == .active
            && !lock.shouldCover && UIApplication.shared.isProtectedDataAvailable
    }

    private func mount(
        _ value: NativeLocalRegistryRead, registry: SwiftDataLocalDataRegistry,
        configuration: NativeStoreConfiguration
    ) async throws {
        let preferences = try await configuration.personServices()
        await configure(preferences, namespace: configuration.isolatedNamespace)
        access = NativeAccessComposition.session(owner: configuration.localOwner.id)
        dataExport = nil
        try configureRestore(registry: registry, configuration: configuration)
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
        let repository = try await selected.open()
        let acceptedSpaceRead = try await repository.ledger.read(spaceID: book.spaceID)
        try Task.checkCancellation()
        try await NativeStoreLog.step("local-registry.sqlite recheck") {
            guard try await registry.read() == value else { throw DomainValidationError.conflict }
        }
        let locale = interface?.value?.displayLocale(overriding: systemLocale) ?? systemLocale
        let acceptedSpace = try ShellSpace.accepted(registry: value, source: acceptedSpaceRead, locale: locale)
        try await configureData(
            value, registry: registry, configuration: configuration, preferences: preferences, deliveries: deliveries)
        try Task.checkCancellation()
        let assistant = try NativeAIComposition.stack(preferences: preferences.aiPreferences, ledger: repository)
        aiSettings = assistant.settings; attachments = repository.attachments
        attachmentsUnavailable = repository.attachments == nil
        capture = assistant.capture; analysis = assistant.analysis
        await configureOverview(
            store: repository.overview, read: acceptedSpaceRead, namespace: selected.isolatedNamespace)
        purchases = await NativePurchaseComposition.session(
            repository.purchases, in: selected, locale: locale, isExample: demoAction != nil)
        life = await NativeLifeComposition.session(repository.life, locale: locale, isExample: demoAction != nil)
        ledger = NativeLedgerComposition.session(repository, preferences: preferences, configuration: selected)
        sync = NativeSyncComposition.session((ledger, repository), registry, (configuration, selected), demoAction) {
            await select($0, registry: registry, configuration: configuration)
        }
        sharing = NativeSyncComposition.sharingSession(
            registry, (configuration, selected), bookName: book.name, demoAction
        ) {
            await select($0, registry: registry, configuration: configuration)
        }
        deviceServices.mount(configuration, isExample: demoAction != nil)
        otherSpaces = .init(registry: registry, configuration: configuration, mounted: book.spaceID)
        let hidden = shell.amountsHidden
        shell = ShellState(space: acceptedSpace); shell.setAmountsHidden(hidden)
        emptyLocalRegistry = false
        await loadLocalBooks(registry: registry, ledger: ledger, configuration: configuration)
    }

    private func loadLocalBooks(
        registry: SwiftDataLocalDataRegistry, ledger: NativeLedgerSession?, configuration: NativeStoreConfiguration
    ) async {
        localBooks = NativeLocalBooksSession(registry: registry, ledger: ledger) {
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
            registry: registry, source: { try await capture.resolver.source(spaceID: $0) },
            services: NativeLedgerComposition.exportServices(deliveries: deliveries),
            capture: { try await capture.service.capture(spaceIDs: $0, at: $1, format: $2) },
            mayDisclose: { mayDisclose })
    }

    private func configureOverview(store: any NativeOverviewStore, read: FinancialEngineRead, namespace: UUID?) async {
        var scopedStore = store
        #if DEBUG
            scopedStore = NativeOverviewTestComposition.store(store, namespace: namespace, read: read)
        #endif
        let session = NativeOverviewContentSession(
            store: scopedStore, scope: .init(ownerID: read.basis.principal, spaceID: read.basis.spaceID))
        await session.load()
        overview = session
    }

    private func select(
        _ value: NativeLocalRegistryRead, registry: SwiftDataLocalDataRegistry,
        configuration: NativeStoreConfiguration
    ) async {
        // A switch that arrives during another mount waits for it. A silent return would leave the earlier book
        // open after the registry selected this one.
        while opening, !leavingExample { try? await Task.sleep(for: .milliseconds(50)) }
        guard !leavingExample else { return }
        opening = true
        defer { opening = false }
        ledger = nil; analysis = nil; aiSettings = nil; attachments = nil; attachmentsUnavailable = false
        localBooks = nil; dataExport = nil; dataRestore = nil; overview = nil
        purchases = nil; sync = nil; sharing = nil; life = nil
        overviewSnapshots.publish(nil)
        emptyLocalRegistry = false
        failed = false
        do {
            guard try await registry.read() == value else { throw DomainValidationError.conflict }
            try await mount(value, registry: registry, configuration: configuration)
        } catch {
            NativeStoreLog.failure("book switch", error)
            failed = true
        }
    }

}

extension NativeAppView {
    private func open() async {
        guard !opening, !leavingExample, ledger == nil else { return }
        opening = true
        defer { opening = false }
        failed = false
        do {
            let configuration = try configurationOverride ?? NativeStoreConfiguration.current()
            let registry = try await configuration.registry()
            let accepted = try await NativeStoreLog.step("local-registry.sqlite read") { try await registry.read() }
            try await mount(accepted, registry: registry, configuration: configuration)
        } catch {
            NativeStoreLog.failure("book open", error)
            failed = true
        }
    }

    private func invalidateFinancialMount() {
        sync = nil; sharing = nil; ledger = nil; analysis = nil; aiSettings = nil; attachments = nil
        attachmentsUnavailable = false; localBooks = nil; dataExport = nil; dataRestore = nil; overview = nil
        purchases = nil; life = nil; overviewSnapshots.publish(nil); emptyLocalRegistry = false; shell.sheet = nil
    }

    private func configureDeletion(
        registry: SwiftDataLocalDataRegistry, configuration: NativeStoreConfiguration,
        deliveries: SwiftDataDeferredDeliveryStore, aiPreferences: SwiftDataAIPreferencesStore
    ) {
        dataDeletion = NativeDataDeletionSession(
            services: .init(
                registry: registry,
                cleanup: NativeDataAggregateDeletionRecovery(
                    registry: registry, files: registry, deliveries: deliveries,
                    aiPreferences: aiPreferences),
                source: { spaceID in
                    let current = try await registry.read()
                    guard let descriptor = current.books.first(where: { $0.spaceID == spaceID }) else {
                        throw DomainValidationError.scopeMismatch
                    }
                    var selected = configuration
                    selected.selectedBook = descriptor
                    return try await selected.open().ledger.read(spaceID: spaceID)
                },
                copies: NativeSyncComposition.copyDeletion(configuration, isExample: demoAction != nil)),
            mayDisclose: { mayDisclose },
            onRetired: { _ in invalidateFinancialMount() },
            onContinue: { await select($0, registry: registry, configuration: configuration) })
    }

    private func configureRestore(
        registry: SwiftDataLocalDataRegistry, configuration: NativeStoreConfiguration
    ) throws {
        var restoreStore: any NativeLocalRestoreRecoveryStore = registry
        #if DEBUG
            restoreStore = try NativeRestorePreparationTesting.store(registry: registry, configuration: configuration)
        #endif
        let archives = NativeDataArchiveEncoder()
        let backup = CryptoKitNativeBackupProtection()
        dataRestore = NativeDataRestoreSession(
            services: .init(
                registry: registry, store: restoreStore,
                preparation: .init(files: NativeLocalBackupFileReader(), encoder: archives, protection: backup),
                recovery: .init(
                    store: restoreStore, encoding: NativeLocalRestoreIntentCodec(), archives: archives,
                    backup: backup, protection: CryptoKitRestoreIntentProtection()),
                source: { spaceID in
                    let current = try await registry.read()
                    guard let descriptor = current.books.first(where: { $0.spaceID == spaceID }) else {
                        throw DomainValidationError.scopeMismatch
                    }
                    var selected = configuration
                    selected.selectedBook = descriptor
                    let services = try await selected.open()
                    return try await services.ledger.read(spaceID: spaceID)
                }),
            mayDisclose: { mayDisclose },
            onAccepted: { await select($0, registry: registry, configuration: configuration) })
    }
}

private extension NativeAppView {

    func configure(_ preferences: NativePersonServices, namespace: UUID?) async {
        let appearance = NativeAppearanceSession(store: preferences.appearance)
        await appearance.load()
        self.appearance = appearance
        let interface = NativeInterfaceSession(store: preferences.interface)
        await interface.load()
        self.interface = interface
        let currencySettings = await NativeRateFeedComposition.session(preferences.currency)
        self.currencySettings = currencySettings
        statistics = await NativeStatisticsComposition.session(preferences.statistics)
        let notifications = NativeNotificationComposition.session(preferences.notifications, namespace: namespace)
        self.notifications = notifications
        notificationNamespace = namespace
        // Every mount shares one store and center, so the newest session retires them; a busy one keeps its work.
        if demoAction != nil { exampleNotifications = exampleNotifications.filter(\.busy) + [notifications] }
        await followDeviceTimeZone()
    }

    /// F-066: recalculates the daily reminder after the device time zone changed, also while the app was not running.
    /// The last seen device zone is a cache; losing it skips at most one change. A busy session keeps the cache, so
    /// the next activation or zone change retries.
    func followDeviceTimeZone() async {
        guard let notifications else { return }
        await NativeNotificationComposition.followDeviceTimeZone(notifications, namespace: notificationNamespace)
    }
}

/// Records why opening a book or leaving the example failed. The stage, domain, and code are public; the
/// description can contain store paths or values, so it stays private.
enum NativeStoreLog {
    private static let logger = Logger(subsystem: "dev.po4yka.veyrandi", category: "store")

    static func failure(_ stage: String, _ error: any Error) {
        let bridged = error as NSError
        logger.error(
            """
            \(stage, privacy: .public) failed: \(bridged.domain, privacy: .public) \(bridged.code, privacy: .public) \
            \(String(reflecting: error), privacy: .private)
            """)
    }

    /// Runs one store step. A failure logs the step name, for example a store file name, and throws the same error,
    /// so callers keep their error handling. The name must not contain paths or user values.
    static func step<T>(_ name: String, _ body: () async throws -> T) async throws -> T {
        do { return try await body() } catch {
            if !(error is CancellationError) { failure("store \(name)", error) }
            throw error
        }
    }
}
