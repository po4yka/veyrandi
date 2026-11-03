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
}
