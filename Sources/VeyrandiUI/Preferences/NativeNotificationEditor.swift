public import Foundation
public import VeyrandiApplication
import VeyrandiCore

public struct NativeNotificationEditor {
    public var time = Date(timeIntervalSinceReferenceDate: 0)
    public var zone = "UTC"
    public private(set) var initialized = false
    private var sentTime = Date(timeIntervalSinceReferenceDate: 0)
    private var sentZone = "UTC"
    public init() {}
    public mutating func receive(_ preferences: NativeNotificationPreferences?, following: Bool = true) {
        guard let preferences else { return }
        let newTime = Date(
            timeIntervalSinceReferenceDate: TimeInterval(preferences.time.hour * 3600 + preferences.time.minute * 60))
        if !initialized || (following && !timeChanged) { time = newTime }
        if !initialized || (following && !zoneChanged) { zone = preferences.timeZoneID }
        if !initialized || following {
            sentTime = newTime
            sentZone = preferences.timeZoneID
        }
        initialized = true
    }

    public var timeChanged: Bool { Self.clock(time) != Self.clock(sentTime) }
    public var zoneChanged: Bool { zone != sentZone }
    public var changed: Bool { timeChanged || zoneChanged }

    public mutating func markSent() {
        sentTime = time
        sentZone = zone
    }

    private static func clock(_ date: Date) -> DateComponents {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar.dateComponents([.hour, .minute], from: date)
    }
}
