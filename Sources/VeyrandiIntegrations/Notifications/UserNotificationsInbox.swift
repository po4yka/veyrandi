import Foundation
import UserNotifications
public import VeyrandiApplication

public struct UserNotificationsInbox: NativeNotificationInboxReading {
    public init() {}

    public func delivered() async -> [NativeInboxEntry] {
        let notifications = await UNUserNotificationCenter.current().deliveredNotifications()
        let entries = notifications.compactMap { notification -> NativeInboxEntry? in
            let request = notification.request
            guard let kind = NativeInboxEntry.Kind(identifier: request.identifier) else { return nil }
            let link = (request.content.userInfo["link"] as? String).flatMap(URL.init(string:))
                .flatMap(SystemSurfaceLink.init(url:))
            return NativeInboxEntry(
                id: request.identifier, kind: kind, title: request.content.title, body: request.content.body,
                date: notification.date, link: link)
        }
        return NativeInboxEntry.ordered(entries)
    }
}
