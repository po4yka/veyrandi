import Foundation
import Observation
import UIKit
import UserNotifications
import VeyrandiApplication

@MainActor
@Observable
final class SystemSurfaceLinkInbox {
    static let shared = SystemSurfaceLinkInbox()

    private(set) var pending: SystemSurfaceLink?

    func receive(_ url: URL) {
        guard let link = SystemSurfaceLink(url: url) else { return }
        pending = link
    }

    func take() -> SystemSurfaceLink? {
        defer { pending = nil }
        return pending
    }
}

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

@MainActor
final class VeyrandiAppDelegate: NSObject, UIApplicationDelegate {
    private let notifications = SystemSurfaceNotificationDelegate()

    func application(
        _ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = notifications
        NativeDiagnosticsSubscriber.shared.start()
        application.registerForRemoteNotifications()
        Task { await NativeBackgroundSync.subscribe() }
        return true
    }

    func application(
        _ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any]
    ) async -> UIBackgroundFetchResult {
        let sync = Task { await NativeBackgroundSync.run() }
        let deadline = Task {
            try await Task.sleep(for: NativeBackgroundSync.pushBudget)
            sync.cancel()
        }
        defer { deadline.cancel() }
        return await sync.value
    }
}
