import ActivityKit
import Foundation
import VeyrandiApplication

enum SystemSurfaceLifeActivityKit {
    struct Desired: Sendable {
        let target: SystemSurfaceLifeActivityTarget
        let spaceID: UUID
        let content: SystemSurfaceLifeActivityContent
    }

    struct Outcome: Sendable {
        let available: Bool
        let failed: Set<SystemSurfaceLifeActivityTarget>
    }

    static func running() -> [SystemSurfaceLifeActivityTarget] {
        Activity<LifeActivityAttributes>.activities.map(\.attributes.target)
    }

    @concurrent
    static func apply(_ desired: [Desired], now: Date, timeZone: TimeZone, foreground: Bool) async -> Outcome {
        let running = Activity<LifeActivityAttributes>.activities
        let available = ActivityAuthorizationInfo().areActivitiesEnabled
        let wanted = available ? desired : []
        for activity in running
        where !wanted.contains(where: {
            $0.target == activity.attributes.target && $0.spaceID == activity.attributes.spaceID
        }) {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        var failed: Set<SystemSurfaceLifeActivityTarget> = []
        for item in wanted {
            let state = ActivityContent(state: item.content, staleDate: nextMidnight(after: now, timeZone: timeZone))
            if let current = running.first(where: {
                $0.attributes.target == item.target && $0.attributes.spaceID == item.spaceID
            }) {
                await current.update(state)
            } else if foreground {
                let attributes = LifeActivityAttributes(
                    kind: item.target.kind, itemID: item.target.id, spaceID: item.spaceID)
                do {
                    _ = try Activity.request(attributes: attributes, content: state, pushType: nil)
                } catch {
                    NativeFailureLog.record("life live activity request", error)
                    failed.insert(item.target)
                }
            }
        }
        return Outcome(available: available, failed: failed)
    }

    private static func nextMidnight(after now: Date, timeZone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.nextDate(
            after: now, matching: DateComponents(hour: 0, minute: 0, second: 0), matchingPolicy: .nextTime)
    }
}
