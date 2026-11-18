public import Foundation
public import VeyrandiApplication
import VeyrandiCore

/// Local time input, separate from accepted notification settings. A field that the person has not changed follows
/// the accepted settings, so a zone that the app moved to the device zone is not written back by the next save.
public struct NativeNotificationEditor {
    public var time = Date(timeIntervalSinceReferenceDate: 0)
    public var zone = "UTC"
    public private(set) var initialized = false
    private var acceptedTime = Date(timeIntervalSinceReferenceDate: 0)
    private var acceptedZone = "UTC"
    public init() {}
    public mutating func receive(_ preferences: NativeNotificationPreferences?) {
        guard let preferences else { return }
        let newTime = Date(
            timeIntervalSinceReferenceDate: TimeInterval(preferences.time.hour * 3600 + preferences.time.minute * 60))
        if !initialized || time == acceptedTime { time = newTime }
        if !initialized || zone == acceptedZone { zone = preferences.timeZoneID }
        acceptedTime = newTime
        acceptedZone = preferences.timeZoneID
        initialized = true
    }
}
