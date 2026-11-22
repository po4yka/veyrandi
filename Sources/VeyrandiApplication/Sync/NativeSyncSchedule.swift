public import Foundation
public import VeyrandiCore

/// When sync runs without a tap. A tap on Sync now always runs. Low Power Mode defers every automatic run except
/// the one after a save, which the person just made.
public enum NativeSyncSchedule {
    /// Nil means no periodic sync while the app is active.
    public static func pollInterval(lowPower: Bool) -> Duration? { lowPower ? nil : .seconds(120) }

    /// The books that a background run syncs, in registry order.
    public static func backgroundBooks(_ books: [SpaceID], syncing: Set<SpaceID>, lowPower: Bool) -> [SpaceID] {
        lowPower ? [] : books.filter(syncing.contains)
    }

    public enum BackgroundOutcome: Equatable, Sendable { case newData, noData, failed }

    public static func backgroundOutcome(changed: Bool, failed: Bool) -> BackgroundOutcome {
        if changed { return .newData }
        return failed ? .failed : .noData
    }

    /// The system decides the actual time; this is the earliest time that the app asks for.
    public static func nextBackgroundRefresh(after instant: Date) -> Date { instant.addingTimeInterval(15 * 60) }
}
