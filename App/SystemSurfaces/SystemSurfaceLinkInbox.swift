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

/// Opens the link of a tapped upcoming-due or purchase reminder and shows those reminders while the app is in front.
final class SystemSurfaceNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        let identifier = notification.request.identifier
        return identifier.hasPrefix("dev.po4yka.veyrandi.upcoming-due.")
            || identifier.hasPrefix("dev.po4yka.veyrandi.purchase.") ? [.banner, .list, .sound] : []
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
        return true
    }
}
