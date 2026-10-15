public import Foundation
public import VeyrandiApplication
import VeyrandiCore

/// Local time input is initialized from the first accepted read, separate from accepted notification settings.
public struct NativeNotificationEditor {
    public var time = Date(timeIntervalSinceReferenceDate: 0)
    public var zone = "UTC"
    public private(set) var initialized = false
    public init() {}
    public mutating func receive(_ preferences: NativeNotificationPreferences?) {
        guard !initialized, let preferences else { return }
        time = Date(
            timeIntervalSinceReferenceDate: TimeInterval(preferences.time.hour * 3600 + preferences.time.minute * 60))
        zone = preferences.timeZoneID
        initialized = true
    }
}
