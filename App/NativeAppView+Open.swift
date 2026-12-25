import Foundation
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

extension NativeAppView {
    func open() async {
        guard !opening, !leavingExample, ledger == nil else { return }
        opening = true
        defer { opening = false }
        failed = false
        do {
            let configuration = try configurationOverride ?? NativeStoreConfiguration.current()
            try await prepare?()
            if access == nil { access = NativeAccessComposition.session(owner: configuration.localOwner.id) }
            let registry = try await configuration.registry()
            let accepted = try await NativeStoreLog.step("local-registry.sqlite read") { try await registry.read() }
            try await mount(accepted, registry: registry, configuration: configuration)
        } catch {
            NativeStoreLog.failure("book open", error)
            dataRestore?.selectedBookFailed = true
            failed = true
        }
    }

    func invalidateFinancialMount() {
        sync = nil; sharing = nil; ledger = nil; analysis = nil; aiSettings = nil; attachments = nil
        attachmentsUnavailable = false; localBooks = nil; dataExport = nil; dataRestore = nil; overview = nil
        purchases = nil; life = nil; ownLife = nil; overviewSnapshots.publish(nil)
        emptyLocalRegistry = false; shell.sheet = nil
    }

    func configureDeletion(
        registry: SwiftDataLocalDataRegistry, configuration: NativeStoreConfiguration,
        deliveries: SwiftDataDeferredDeliveryStore, aiPreferences: SwiftDataAIPreferencesStore
    ) {
        dataDeletion = NativeDataDeletionSession(
            services: NativeMountComposition.deletionServices(
                registry: registry, configuration: configuration, deliveries: deliveries,
                aiPreferences: aiPreferences, isExample: demoAction != nil),
            now: Date.init, mayDisclose: { mayDisclose },
            onRetired: { _ in invalidateFinancialMount() },
            onContinue: { await select($0, registry: registry, configuration: configuration) })
    }

    func configureRestore(
        registry: SwiftDataLocalDataRegistry, configuration: NativeStoreConfiguration
    ) throws {
        dataRestore = NativeDataRestoreSession(
            services: try NativeMountComposition.restoreServices(registry: registry, configuration: configuration),
            now: Date.init, mayDisclose: { mayDisclose },
            onAccepted: { await select($0, registry: registry, configuration: configuration) })
    }
}

extension NativeAppView {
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
        if demoAction != nil { exampleNotifications = exampleNotifications.filter(\.busy) + [notifications] }
    }

    var mountedNotificationSession: ObjectIdentifier? {
        guard ledger != nil || (emptyLocalRegistry && localBooks != nil) else { return nil }
        return notifications.map(ObjectIdentifier.init)
    }

    func followDeviceTimeZone() async {
        guard let notifications, mountedNotificationSession != nil else { return }
        await NativeNotificationComposition.followDeviceTimeZone(notifications, namespace: notificationNamespace)
    }
}
