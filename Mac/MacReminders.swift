import Foundation
import Observation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

@MainActor @Observable
final class MacReminders {
    struct Request: Equatable {
        let source: MacWidgetPublisher.Source?
        let preferences: SystemSurfacePreferences
        let authorization: NativeNotificationAuthorization?
    }

    let available = ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_BOOK"] == nil
    private(set) var session: NativeNotificationSession?
    private(set) var loading = false
    private(set) var unavailable = false
    private(set) var failed = false
    private var previous: Request?
    private var work: Task<Void, Never>?
    @ObservationIgnored private lazy var center = UserNotificationsUpcomingDueCenter()
    @ObservationIgnored private lazy var warnings = UserNotificationsBudgetWarningCenter()
    var preferences = SystemSurfacePreferenceStore.read(namespace: nil) {
        didSet {
            if available { SystemSurfacePreferenceStore.persist(preferences, namespace: nil) }
        }
    }

    func start(_ root: URL) async {
        guard available, !loading, session == nil else { return }
        loading = true
        defer { loading = false }
        do {
            let store = try await Self.store(root)
            let value = NativeNotificationComposition.session(store, namespace: nil)
            session = value
            unavailable = false
            await NativeNotificationComposition.followDeviceTimeZone(value, namespace: nil)
        } catch { unavailable = true }
    }

    @concurrent private static func store(_ root: URL) async throws -> SwiftDataNotificationStore {
        try SwiftDataNotificationStore(storeURL: root.appending(path: "notifications.sqlite"))
    }

    func refreshZone() async {
        if let session {
            await NativeNotificationComposition.followDeviceTimeZone(session, namespace: nil)
        }
    }

    func request(_ source: MacWidgetPublisher.Source?) -> Request? {
        guard available,
            preferences.upcomingReminders || preferences.renewalReminders || preferences.monthlyReview
                || preferences.budgetWarnings
        else { return nil }
        return Request(source: source, preferences: preferences, authorization: session?.status?.authorization)
    }

    func publish(_ request: Request?, read: FinancialEngineRead?, retry: Bool = false) {
        guard available, retry || previous != request else { return }
        previous = request
        let pending = work
        pending?.cancel()
        work = Task {
            await pending?.value
            guard !Task.isCancelled else { return }
            do {
                if let request, let source = request.source, let read, source.basis == read.basis {
                    let snapshot = try await MacWidgetPublisher.snapshot(source, read: read)
                    try Task.checkCancellation()
                    try await schedule(snapshot, preferences: request.preferences, source: source)
                } else {
                    try await center.removeUpcomingDue(now: Date())
                }
                if !Task.isCancelled { failed = false }
            } catch {
                if !Task.isCancelled { failed = true }
            }
        }
    }

    func retry(_ read: FinancialEngineRead?) {
        publish(previous, read: read, retry: true)
    }

    private func schedule(
        _ snapshot: SystemSurfaceSnapshot, preferences: SystemSurfacePreferences, source: MacWidgetPublisher.Source
    )
        async throws
    {
        guard case .ready(let content) = snapshot.state else {
            try await center.removeUpcomingDue(now: Date())
            return
        }
        let reminders = snapshot.macReminders(preferences)
        try await center.replaceUpcomingDue(
            reminders, locale: source.locale, timeZone: source.timeZone,
            now: snapshot.generatedAt)
        try Task.checkCancellation()
        if preferences.budgetWarnings {
            let over = SystemSurfaceBudgetWarning.warnings(
                content.budgets, spaceID: content.spaceID, appLocked: false, showAmounts: false)
            try await warnings.send(
                over, spaceID: content.spaceID, activeIDs: SystemSurfaceBudgetWarning.activeIDs(in: content.budgets),
                locale: source.locale)
        }
    }
}
