public import Foundation
public import VeyrandiCore

public enum NativeSyncSchedule {
    public enum Foreground: Equatable, Sendable {
        case inactive, once, polling

        public init(active: Bool, enabled: Bool, lowPower: Bool) {
            guard active && enabled else { self = .inactive; return }
            self = lowPower ? .once : .polling
        }
    }

    public static func pollInterval(lowPower: Bool) -> Duration? { lowPower ? nil : .seconds(120) }

    public static func backgroundBooks(_ books: [SpaceID], syncing: Set<SpaceID>, lowPower: Bool) -> [SpaceID] {
        lowPower ? [] : books.filter(syncing.contains)
    }

    public enum BackgroundOutcome: Equatable, Sendable { case newData, noData, failed }

    public static func backgroundOutcome(changed: Bool, failed: Bool) -> BackgroundOutcome {
        if changed { return .newData }
        return failed ? .failed : .noData
    }

    public static func nextBackgroundRefresh(after instant: Date) -> Date { instant.addingTimeInterval(15 * 60) }
}
