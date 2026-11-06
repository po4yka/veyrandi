import Foundation
import VeyrandiApplication
import VeyrandiIntegrations
import VeyrandiUI

/// Opens the notification session of a mount. An isolated test namespace gets its own center.
enum NativeNotificationComposition {
    @MainActor
    static func session(_ store: any NativeNotificationStore, namespace: UUID?) -> NativeNotificationSession {
        var store = store
        #if DEBUG
            store = NativeNotificationTestComposition.store(store, namespace: namespace)
        #endif
        return NativeNotificationSession(
            service: NativeNotificationService(
                store: store, center: UserNotificationsDailyLoggingCenter(isolatedTestNamespace: namespace))
        )
    }

    @MainActor
    static func followDeviceTimeZone(_ notifications: NativeNotificationSession, namespace: UUID?) async {
        let key = "native.notifications.device-zone" + (namespace.map { "." + $0.uuidString } ?? "")
        NSTimeZone.resetSystemTimeZone()
        let current = TimeZone.current.identifier
        let previous = UserDefaults.standard.string(forKey: key) ?? current
        if previous != current {
            if notifications.status == nil { await notifications.load() }
            guard await notifications.followDeviceTimeZone(current, previous: previous) else { return }
        }
        UserDefaults.standard.set(current, forKey: key)
    }
}
