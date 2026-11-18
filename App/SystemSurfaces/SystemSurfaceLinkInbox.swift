import Foundation
import Observation
import UIKit
import UserNotifications
import VeyrandiApplication

/// Keeps the one link that a system surface opened until a ledger is mounted. A newer link replaces it.
@MainActor
@Observable
final class SystemSurfaceLinkInbox {
    static let shared = SystemSurfaceLinkInbox()

    private(set) var pending: SystemSurfaceLink?

    /// Accepts only a well-formed Veyrandi link. Any other URL is ignored.
    func receive(_ url: URL) {
        guard let link = SystemSurfaceLink(url: url) else { return }
        pending = link
    }

    func take() -> SystemSurfaceLink? {
        defer { pending = nil }
        return pending
    }
}

/// Opens the link of a tapped reminder, and shows upcoming-due and purchase reminders and budget warnings while the
/// app is in front. A budget warning usually comes right after a save, so the app is open then.
final class SystemSurfaceNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        let shown = [
            "dev.po4yka.veyrandi.upcoming-due.", "dev.po4yka.veyrandi.purchase.", "dev.po4yka.veyrandi.budget-warning.",
        ]
        return shown.contains { notification.request.identifier.hasPrefix($0) } ? [.banner, .list, .sound] : []
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let text = response.notification.request.content.userInfo["link"] as? String,
            let url = URL(string: text)
        else { return }
        await MainActor.run { SystemSurfaceLinkInbox.shared.receive(url) }
    }
}

/// Installs the notification delegate before launch finishes, so a tap that launches the app reaches it.
@MainActor
final class VeyrandiAppDelegate: NSObject, UIApplicationDelegate {
    private let notifications = SystemSurfaceNotificationDelegate()

    func application(
        _ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = notifications
        NativeDiagnosticsSubscriber.shared.start()
        NativeAutomaticBackupComposition.register()
        application.registerForRemoteNotifications()
        Task { await NativeBackgroundSync.subscribe() }
        return true
    }

    /// iCloud sends a silent push when another device saved a change.
    func application(
        _ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any]
    ) async -> UIBackgroundFetchResult {
        await NativeBackgroundSync.runForPush() ? .newData : .noData
    }
}
