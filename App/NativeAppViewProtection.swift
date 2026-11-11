import SwiftUI

/// The notifications that report whether protected data can be read.
extension NativeAppView {
    var protectionUnavailable: NotificationCenter.Publisher {
        NotificationCenter.default.publisher(for: UIApplication.protectedDataWillBecomeUnavailableNotification)
    }

    var protectionAvailable: NotificationCenter.Publisher {
        NotificationCenter.default.publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)
    }
}
