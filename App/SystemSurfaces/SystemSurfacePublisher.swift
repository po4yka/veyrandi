import AppIntents
import Foundation
import UIKit
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import WidgetKit

@MainActor
final class SystemSurfacePublisher {
    private let writer: SystemSurfaceSnapshotWriter
    private let reload: @Sendable () -> Void
    private let reminders: any NativeUpcomingDueCenter
    private let warnings: any NativeBudgetWarningCenter
    private let lifeTime: any NativeLifeTimeReminderCenter
    private(set) var task: Task<Void, Never>?
    private let namespace: UUID?
    private var revokedNotificationDetails = false

    init(
        namespace: UUID?, lifeTimeNotifications: any NativeNotificationList = UserNotificationsList(),
        reload: @escaping @Sendable () -> Void = { WidgetCenter.shared.reloadAllTimelines() }
    ) {
        self.namespace = namespace
        self.reload = reload
        writer = SystemSurfaceSnapshotWriter(reload: reload)
        reminders = UserNotificationsUpcomingDueCenter(isolatedTestNamespace: namespace)
        warnings = UserNotificationsBudgetWarningCenter(isolatedTestNamespace: namespace)
        lifeTime = UserNotificationsLifeTimeReminderCenter(
            isolatedTestNamespace: namespace, list: lifeTimeNotifications)
    }

    func invalidate() {
        let previous = task
        previous?.cancel()
        SystemSurfaceSnapshotWriter.invalidate(reload: reload)
        let lifeTime = self.lifeTime
        var background = UIBackgroundTaskIdentifier.invalid
        let end: @MainActor @Sendable () -> Void = {
            guard background != .invalid else { return }
            UIApplication.shared.endBackgroundTask(background)
            background = .invalid
        }
        background = UIApplication.shared.beginBackgroundTask(withName: "life-time revoke", expirationHandler: end)
        task = Task {
            defer { end() }
            await previous?.value
            await lifeTime.revoke()
        }
    }

    private static func signalCatalog(_ publication: SystemSurfacePublication) {
        #if DEBUG
            if case .space(let input) = publication, !input.appLocked {
                NativeAutomationCatalogSignal.shared.written(spaceID: input.read.ledger.spaceID.rawValue)
            }
        #endif
    }

    func publish(_ publication: SystemSurfacePublication, preferences: SystemSurfacePreferences, locale: Locale) {
        let previous = task
        previous?.cancel()
        let generation = SystemSurfaceSnapshotWriter.generation
        let writer = self.writer
        task = Task {
            await previous?.value
            guard !Task.isCancelled else { return }
            await revokeNotificationDetails()
            guard !Task.isCancelled else { return }
            let published: SystemSurfacePublished
            do {
                published = try await writer.publish(publication, generation: generation)
            } catch {
                NativeFailureLog.record("system surface publish", error)
                return
            }
            guard !Task.isCancelled else { return }
            Self.signalCatalog(publication)
            await announce(published, preferences: preferences, locale: locale)
            await remind(published, schedule: publication.lifeTime?.reminder, locale: locale)
        }
    }

    private func revokeNotificationDetails() async {
        guard !revokedNotificationDetails else { return }
        do {
            try await NativeFinancialNotificationPrivacy.revoke(namespace: namespace)
            revokedNotificationDetails = true
        } catch {
            NativeFailureLog.record("notification privacy revoke", error)
        }
    }

    private func remind(
        _ published: SystemSurfacePublished, schedule: SystemSurfaceLifeTimeSource.Schedule?, locale: Locale
    ) async {
        guard !Task.isCancelled else { return }
        let snapshot = published.snapshot
        if let values = published.lifeTime, let schedule {
            await lifeTime.replace(
                values, schedule: schedule, locale: locale,
                timeZone: DomainTimeZone.zone(for: snapshot.timeZoneID) ?? .current, now: snapshot.generatedAt)
        } else {
            await lifeTime.revoke()
        }
    }

    private func announce(
        _ published: SystemSurfacePublished, preferences: SystemSurfacePreferences, locale: Locale
    ) async {
        let snapshot = published.snapshot
        let appLocked = snapshot.state == .locked
        let timeZone = TimeZone(identifier: snapshot.timeZoneID) ?? .current
        let activity = SystemSurfaceTripActivity.content(
            appLocked ? nil : published.content, day: snapshot.day, now: snapshot.generatedAt,
            palette: snapshot.palette)
        var trip: SystemSurfaceLiveActivity.Trip?
        if let content = published.content, let activity, let value = content.trip {
            trip = .init(tripID: value.tripID, spaceID: content.spaceID, content: activity)
        }
        guard !Task.isCancelled else { return }
        await SystemSurfaceLiveActivity.apply(
            trip, allowed: preferences.tripLiveActivity, now: snapshot.generatedAt, timeZone: timeZone,
            foreground: UIApplication.shared.applicationState == .active)
        VeyrandiShortcuts.updateAppShortcutParameters()
        guard !Task.isCancelled else { return }
        let due = SystemSurfaceDueReminder.reminders(
            published.content, day: snapshot.day, amountsHidden: snapshot.amountsHidden,
            appLocked: appLocked, showAmounts: false, plan: .init(preferences))
        do {
            try await reminders.replaceUpcomingDue(
                due, locale: locale, timeZone: timeZone, now: snapshot.generatedAt)
        } catch {
            NativeFailureLog.record("system surface due reminders", error)
        }
        if preferences.budgetWarnings, let content = published.content, !Task.isCancelled {
            let over = SystemSurfaceBudgetWarning.warnings(
                content.budgets, spaceID: content.spaceID, appLocked: appLocked,
                showAmounts: false)
            do {
                try await warnings.send(
                    over, spaceID: content.spaceID,
                    activeIDs: SystemSurfaceBudgetWarning.activeIDs(in: content.budgets),
                    locale: locale)
            } catch {
                NativeFailureLog.record("system surface budget warnings", error)
            }
        }
    }
}
