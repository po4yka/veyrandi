import ActivityKit
import Foundation
import VeyrandiApplication

enum SystemSurfaceLiveActivity {
    struct Trip: Sendable {
        let tripID: UUID
        let spaceID: UUID
        let content: SystemSurfaceTripActivityContent
    }

    @concurrent
    static func apply(_ trip: Trip?, allowed: Bool, now: Date, timeZone: TimeZone, foreground: Bool) async {
        let running = Activity<TripActivityAttributes>.activities
        let enabled = allowed && ActivityAuthorizationInfo().areActivitiesEnabled
        for activity in running
        where !enabled || activity.attributes.tripID != trip?.tripID || activity.attributes.spaceID != trip?.spaceID {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        guard enabled, let trip else { return }
        let state = ActivityContent(
            state: trip.content,
            staleDate: nextMidnight(after: now, timeZone: timeZone))
        if let current = running.first(where: {
            $0.attributes.tripID == trip.tripID && $0.attributes.spaceID == trip.spaceID
        }) {
            await current.update(state)
        } else if foreground {
            do {
                _ = try Activity.request(
                    attributes: TripActivityAttributes(tripID: trip.tripID, spaceID: trip.spaceID), content: state,
                    pushType: nil)
            } catch {
                NativeFailureLog.record("trip live activity request", error)
            }
        }
    }

    private static func nextMidnight(after now: Date, timeZone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.nextDate(
            after: now, matching: DateComponents(hour: 0, minute: 0, second: 0), matchingPolicy: .nextTime)
    }
}
