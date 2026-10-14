import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

/// Composes concrete local services. No view constructs a database or provider client.
@MainActor
struct NativeAppView: View {
    @State private var shell = ShellState(space: .personal(locale: .current))
    @State private var ledger: NativeLedgerSession?
    @State private var appearance: NativeAppearanceSession?
    @State private var interface: NativeInterfaceSession?
    @State private var currencySettings: NativeCurrencySession?
    @State private var analysis: NativeAnalysisSession?
    @State private var notifications: NativeNotificationSession?
    @Environment(\.locale) private var systemLocale
    @State private var failed = false
    @State private var opening = false
    @State private var lock = NativeLockComposition.session()

    var body: some View {
        Group {
            if let ledger {
                AppShell(state: shell, ledger: ledger)
            } else if failed {
                ContentUnavailableView {
                    Label {
                        Text("Your records could not be opened.", bundle: VeyrandiTypography.localizationBundle)
                    } icon: {
                        Image(systemName: "exclamationmark.circle")
                    }
                } actions: {
                    Button {
                        Task { await open() }
                    } label: {
                        Text("Retry", bundle: VeyrandiTypography.localizationBundle)
                    }
                    .disabled(opening)
                }
            } else {
                ProgressView()
            }
        }
        .privacyCover(state: shell)
        .applicationLock(lock)
        .nativeAppearance(appearance)
        .nativeInterface(interface)
        .nativeCurrency(currencySettings)
        .nativeAnalysis(analysis)
        .nativeNotifications(notifications)
        .onChange(of: interface?.value) {
            shell.refreshPersonalSpace(
                locale: interface?.value?.displayLocale(overriding: systemLocale) ?? systemLocale)
        }
        .onChange(of: lock.preference) { NativeLockComposition.persist(lock.preference) }
        .task { if ledger == nil { await open() } }
    }

    private func open() async {
        guard !opening, ledger == nil else { return }
        opening = true
        defer { opening = false }
        failed = false
        do {
            let configuration = try NativeStoreConfiguration.current()
            let repository = try await configuration.open()
            try Task.checkCancellation()
            let appearance = NativeAppearanceSession(store: repository.appearance)
            await appearance.load()
            self.appearance = appearance
            let interface = NativeInterfaceSession(store: repository.interface)
            await interface.load()
            self.interface = interface
            let currencySettings = NativeCurrencySession(store: repository.currency)
            await currencySettings.load()
            self.currencySettings = currencySettings
            let notifications = NativeNotificationSession(
                service: NativeNotificationService(
                    store: repository.notifications,
                    center: UserNotificationsDailyLoggingCenter(isolatedTestNamespace: configuration.isolatedNamespace))
            )
            await notifications.load()
            self.notifications = notifications
            analysis = NativeAnalysisSession(
                service: NativeAnalysisService(
                    repository: repository.ledger, model: NativeAnalysisComposition.model(), history: repository.history
                ))
            ledger = NativeLedgerSession(
                repository: repository.ledger, draftStore: repository.drafts,
                entryDefaultsStore: repository.entryDefaults, reviewStore: repository.reviews,
                planningDraftStore: repository.planningDrafts, executor: repository.executor,
                spaceID: configuration.spaceID, deviceID: configuration.deviceID)
        } catch {
            failed = true
        }
    }
}

private struct NativeLocalServices: Sendable {
    let ledger: any LedgerRepository
    let drafts: SwiftDataEntryDraftStore
    let entryDefaults: SwiftDataEntryDefaultsStore
    let appearance: SwiftDataAppearanceStore
    let interface: SwiftDataInterfaceStore
    let currency: SwiftDataCurrencyStore
    let history: SwiftDataAnalysisHistoryStore
    let notifications: SwiftDataNotificationStore
    let reviews: SwiftDataLedgerCommandReviewStore
    let planningDrafts: SwiftDataPlanningDraftStore
    let executor: any NativeReviewedCommandExecutor
}

private struct NativeStoreConfiguration: Sendable {
    let url: URL
    let spaceID: SpaceID
    let deviceID: UUID
    let localOwner: LocalIdentity
    let isolatedNamespace: UUID?

    private var preferenceURL: URL {
        let directory = url.deletingLastPathComponent()
        return isolatedNamespace == nil ? directory.deletingLastPathComponent() : directory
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
            url: support.appending(path: "Veyrandi/investment-native/ledger.sqlite"),
            spaceID: SpaceID(identifier("native.investment.personal-space")), deviceID: identifier("native.device"),
            localOwner: LocalIdentity(id: .init(identifier("native.local-owner")), displayName: "Personal"),
            isolatedNamespace: nil)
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
    func open() async throws -> NativeLocalServices {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        let ledger = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: spaceID, localOwner: localOwner)
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: url.deletingLastPathComponent().appending(path: "ledger-reviews.sqlite"), spaceID: spaceID)
        var executor: any NativeReviewedCommandExecutor = SwiftDataReviewedCommandExecutor(
            ledger: ledger, reviews: reviews)
        #if DEBUG
            let failureRequested = ProcessInfo.processInfo.arguments.contains("-native-test-review-save-failure")
            if isolatedNamespace != nil, failureRequested {
                executor = NativeReviewTestingExecutor(
                    writable: ledger, reviews: reviews, url: url, spaceID: spaceID, owner: localOwner)
            }
        #endif
        return try NativeLocalServices(
            ledger: ledger,
            drafts: SwiftDataEntryDraftStore(
                storeURL: url.deletingLastPathComponent().appending(path: "basis-entry-drafts.sqlite"), spaceID: spaceID
            ),
            entryDefaults: SwiftDataEntryDefaultsStore(
                storeURL: preferenceURL.appending(path: "entry-defaults.sqlite")),
            appearance: SwiftDataAppearanceStore(
                storeURL: preferenceURL.appending(path: "appearance.sqlite")),
            interface: SwiftDataInterfaceStore(
                storeURL: preferenceURL.appending(path: "interface.sqlite")),
            currency: SwiftDataCurrencyStore(
                storeURL: preferenceURL.appending(path: "currency.sqlite")),
            history: SwiftDataAnalysisHistoryStore(
                storeURL: url.deletingLastPathComponent().appending(path: "analysis-history.sqlite"), spaceID: spaceID),
            notifications: SwiftDataNotificationStore(
                storeURL: preferenceURL.appending(path: "notifications.sqlite")),
            reviews: reviews,
            planningDrafts: SwiftDataPlanningDraftStore(
                storeURL: url.deletingLastPathComponent().appending(path: "planning-drafts.sqlite"), spaceID: spaceID),
            executor: executor
        )
    }

}
