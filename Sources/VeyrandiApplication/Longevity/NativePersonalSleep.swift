public import Foundation
public import VeyrandiCore

public protocol NativeSleepSource: Sendable {
    var isAvailable: Bool { get }
    func accessRequested() async -> Bool
    func requestAccess() async throws
    func asleep(since start: Date) async throws -> [DateInterval]
}

public enum NativePersonalSleep {
    public static func meanMinutes(
        from source: NativeSleepSource, now: Date, calendar: Calendar = .current
    ) async -> Int? {
        guard source.isAvailable, await source.accessRequested(),
            let start = calendar.date(byAdding: .day, value: -(PersonalSleep.nights + 1), to: now)
        else { return nil }
        do {
            let asleep = try await source.asleep(since: start)
            return PersonalSleep.meanMinutes(asleep: asleep, now: now, calendar: calendar)
        } catch {
            NativeFailureLog.record("sleep read", error)
            return nil
        }
    }
}
