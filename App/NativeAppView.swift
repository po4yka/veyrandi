import Foundation
import Metal
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

@MainActor
struct NativeAppView: View {
    private static let unitRingShaderAvailable = MTLCreateSystemDefaultDevice() != nil
    let configurationOverride: NativeStoreConfiguration?
    let demoAction: (() async throws -> Void)?
    let resetExample: (() async -> Void)?
    init(
        configuration: NativeStoreConfiguration? = nil, demoAction: (() async throws -> Void)? = nil,
        resetExample: (() async -> Void)? = nil
    ) {
        configurationOverride = configuration; self.demoAction = demoAction; self.resetExample = resetExample
        _lock = State(initialValue: NativeLockComposition.session(namespace: configuration?.isolatedNamespace))
        _shell = State(
            initialValue: ShellState(
                space: .personal(locale: .current), now: Date(),
                amountsHidden: NativeAmountsHiddenPreference.stored(namespace: configuration?.isolatedNamespace)))
    }

    @State var shell: ShellState
    @State var ledger: NativeLedgerSession?
    @State var appearance: NativeAppearanceSession?
    @State var interface: NativeInterfaceSession?
    @State var currencySettings: NativeCurrencySession?
    @State var statistics: NativeStatisticsSession?
    @State var analysis: NativeAnalysisSession?
    @State var capture = NativeCaptureComposition.services()
    @State var aiSettings: NativeAISettingsSession?
    @State var attachments: SwiftDataAttachmentStore?
    @State var attachmentsUnavailable = false
    @State var notifications: NativeNotificationSession?
    @State var notificationNamespace: UUID?
    @State var exampleNotifications: [NativeNotificationSession] = []
    @State var leavingExample = false; @State var exitFailed = false
    @State var localBooks: NativeLocalBooksSession?; @State var otherSpaces: SystemSurfaceOtherSpaces?
    @State var dataExport: NativeDataExportSession?
    @State var dataRestore: NativeDataRestoreSession?
    @State var dataDeletion: NativeDataDeletionSession?
    @State var overview: NativeOverviewContentSession?
    @State var purchases: NativePurchaseSession?; @State var sync: NativeSyncSession?
    @State var sharing: NativeSharingSession?
    @State var life: NativeLifeSession?
    @State var ownLife: NativeLifeSession?
    @State var access: NativeAccessSession?
    @State var deviceServices = NativeDeviceServices()
    @State var overviewSnapshots = NativeOverviewSnapshotSession()
    @State var emptyLocalRegistry = false
    @Environment(\.locale) var systemLocale
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.nativeOverviewReferenceDate) private var inheritedReferenceDate
    @Environment(\.nativeOverviewValuationInstant) private var inheritedValuationInstant
    @State var failed = false
    @State var opening = false
    @State var lock: AppLockSession
    @State var protectedDataAvailable = UIApplication.shared.isProtectedDataAvailable
    @Environment(\.nativeLongevity) private var longevity

    private var lifeTime: NativeLifeTime? {
        purchases.flatMap {
            NativeLifeTime(
                settings: $0.book.settings, jobs: life?.book?.jobs ?? [], rates: currencySettings?.value?.activeRates)
        }
    }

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
                NativeOpenFailure(
                    isExample: demoAction != nil, reset: resetExample.map { _ in requestExampleReset },
                    retry: { Task { await open() } }, opening: opening, leavingExample: leavingExample,
                    restore: demoAction == nil ? dataRestore : nil)
            } else {
                ProgressView()
            }
        }
        .disabled(leavingExample)
        .environment(\.unitRingShaderAvailable, Self.unitRingShaderAvailable)
        .environment(\.nativeOverviewReferenceDate, usesExampleReference ? inheritedReferenceDate : nil)
        .environment(\.nativeOverviewValuationInstant, usesExampleReference ? inheritedValuationInstant : nil)
        .environment(\.nativeRootNotice, demoAction.map { _ in AnyView(exampleNotice) })
        .safeAreaInset(edge: .top, spacing: 0) {
            if ledger?.book?.accounts.isEmpty != false, demoAction != nil { exampleBanner }
        }
        .alert(
            Text("The change could not be saved. Try again.", bundle: Bundle.veyrandiUI),
            isPresented: $exitFailed
        ) {
            Button(action: leaveExample) { Text("Retry", bundle: Bundle.veyrandiUI) }
            Button(role: .cancel) {
            } label: {
                Text("Cancel", bundle: Bundle.veyrandiUI)
            }
        }
        .privacyCover(state: shell)
        .nativeWhatsNew(shell: shell, lock: lock, namespace: configurationOverride?.isolatedNamespace)
        .applicationLock(lock)
        .nativeAppearance(appearance)
        .nativeInterface(interface)
        .nativeCurrency(currencySettings).nativeStatistics(statistics)
        .nativeSync(sync, generation: ledger?.book?.generation.rawValue)
        .nativeBackgroundSyncReload(ledger: ledger, sync: sync, life: life)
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
        .environment(\.nativePersonalAPIStore, NativePersonalAPILocation.store)
        .environment(\.nativeNotificationInbox, UserNotificationsInbox())
        .environment(\.nativeDevicePreferences, NativeDevicePreferenceComposition.shared)
        .environment(\.nativeAppIconSession, NativeAppIconComposition.shared)
        .environment(\.lumenOpticsMotion, NativeLightOpticsMotion.shared)
        .nativePurchases(purchases)
        .nativeLife(life, own: ownLife)
        .nativeAccess(access).nativeDeviceServices(deviceServices, ledger: ledger, shell: shell, lock: lock)
        .nativePurchaseReminders(ledger: ledger, purchases: purchases)
        .nativeWarrantyReminders(life, now: Date.init)
        .lifeActivities(life: life, spaceID: ledger?.spaceID.rawValue, lock: lock)
        .nativeOverviewSnapshots(overviewSnapshots)
        .systemSurfaces(
            .init(
                shell: shell, ledger: ledger, currency: currencySettings, overview: overview,
                notifications: notifications, lock: lock,
                locale: interface?.value?.displayLocale(overriding: systemLocale) ?? systemLocale.withFinancialMonths,
                namespace: configurationOverride?.isolatedNamespace, example: demoAction != nil,
                palette: appearance?.value.palette ?? .slate, localBooks: localBooks, otherSpaces: otherSpaces,
                lifeTime: longevity?.model.outputs(time: lifeTime), life: life)
        )
        .onChange(of: dataDeletion?.unknown) { _, unknown in
            if unknown == true { invalidateFinancialMount() }
        }
        .onChange(of: interface?.value) {
            shell.refreshSpace(
                locale: interface?.value?.displayLocale(overriding: systemLocale) ?? systemLocale.withFinancialMonths)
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
        .onChange(of: shell.amountsHidden) { _, hidden in
            NativeAmountsHiddenPreference.persist(hidden, namespace: configurationOverride?.isolatedNamespace)
        }
        .onChange(of: lock.hidesInAppSwitcher) {
            NativeLockComposition.persist(
                hidesInAppSwitcher: lock.hidesInAppSwitcher, namespace: configurationOverride?.isolatedNamespace)
        }
        .onReceive(protectionUnavailable) { _ in protectedDataAvailable = false }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            Task { await followDeviceTimeZone() }
        }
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
        #if DEBUG
            .overlay(alignment: .topTrailing) {
                if let notificationNamespace, NativeTestNotificationRead.shared.pending == notificationNamespace {
                    Text(verbatim: "Notification read pending")
                    .accessibilityIdentifier("native.test.notificationReadPending")
                    .allowsHitTesting(false)
                }
            }
        #endif
        .task(id: mountedNotificationSession) { await followDeviceTimeZone() }
        .task {
            if ledger == nil, dataDeletion?.unknown != true, dataDeletion?.hasUnacknowledgedResult != true {
                await open()
            }
        }
    }

}
