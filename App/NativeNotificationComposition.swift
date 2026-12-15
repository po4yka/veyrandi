import Foundation
import VeyrandiApplication
import VeyrandiIntegrations
#if os(iOS)
    import VeyrandiUI
#endif

enum NativeNotificationComposition {
    @MainActor
    static func session(_ store: any NativeNotificationStore, namespace: UUID?) -> NativeNotificationSession {
        var store = store
        var center: any NativeNotificationCenter = UserNotificationsDailyLoggingCenter(isolatedTestNamespace: namespace)
        #if DEBUG && os(iOS)
            store = NativeNotificationTestComposition.store(store, namespace: namespace)
            center = NativeNotificationTestComposition.center(center, namespace: namespace)
        #endif
        return NativeNotificationSession(service: NativeNotificationService(store: store, center: center))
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
        } else if notifications.status != nil {
            await notifications.load()
        }
        UserDefaults.standard.set(current, forKey: key)
    }
}
