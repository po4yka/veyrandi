public import Foundation
public import VeyrandiApplication
import VeyrandiCore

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
