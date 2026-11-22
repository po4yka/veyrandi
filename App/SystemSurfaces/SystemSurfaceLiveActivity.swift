import ActivityKit
import Foundation
import VeyrandiApplication

/// Starts, updates, and ends the trip Live Activity from the foreground app. It submits only projected content and
/// requests no push token. It runs off the main actor, because an activity handle is not sendable.
enum SystemSurfaceLiveActivity {
    struct Trip: Sendable {
        let tripID: UUID
        let spaceID: UUID
        let content: SystemSurfaceTripActivityContent
    }

    /// A new activity starts only while `foreground` is true; a running one is updated or ended in any state.
    @concurrent
    static func apply(_ trip: Trip?, now: Date, timeZone: TimeZone, foreground: Bool) async {
        let running = Activity<TripActivityAttributes>.activities
        let enabled = ActivityAuthorizationInfo().areActivitiesEnabled
        for activity in running
        where !enabled || activity.attributes.tripID != trip?.tripID || activity.attributes.spaceID != trip?.spaceID {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        guard enabled, let trip else { return }
        let state = ActivityContent(
            state: SystemSurfaceTripActivity.payload(trip.content),
            staleDate: nextMidnight(after: now, timeZone: timeZone))
        if let current = running.first(where: {
            $0.attributes.tripID == trip.tripID && $0.attributes.spaceID == trip.spaceID
        }) {
            await current.update(state)
        } else if foreground {
            _ = try? Activity.request(
                attributes: TripActivityAttributes(tripID: trip.tripID, spaceID: trip.spaceID), content: state,
                pushType: nil)
        }
    }

    /// The day count changes at midnight, so the content is stale after it.
    private static func nextMidnight(after now: Date, timeZone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.nextDate(
            after: now, matching: DateComponents(hour: 0, minute: 0, second: 0), matchingPolicy: .nextTime)
    }
}
