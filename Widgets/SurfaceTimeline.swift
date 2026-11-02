import Foundation
import VeyrandiApplication
import WidgetKit

/// One timeline entry: the snapshot that the host app wrote, shown at `date`.
struct SurfaceEntry: TimelineEntry {
    let date: Date
    let snapshot: SystemSurfaceSnapshot?
    /// True for the system placeholder, which draws the layout with redacted figures.
    let isPlaceholder: Bool
}

/// Reads the snapshot that the host app wrote. The extension never calculates or invents a value.
///
/// The timeline has the current entry and one entry at each of the next two local midnights, so day counts and the
/// stale caption stay true without a refresh. The policy is `never`: the host app reloads the timelines when it
/// writes a new snapshot.
struct SurfaceProvider: TimelineProvider {
    func placeholder(in context: Context) -> SurfaceEntry {
        SurfaceEntry(date: .now, snapshot: nil, isPlaceholder: true)
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (SurfaceEntry) -> Void) {
        let snapshot = SystemSurfaceSnapshotReader.read()
        completion(SurfaceEntry(date: .now, snapshot: snapshot, isPlaceholder: snapshot == nil && context.isPreview))
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<SurfaceEntry>) -> Void) {
        let snapshot = SystemSurfaceSnapshotReader.read()
        let now = Date.now
        let zone = snapshot.flatMap { TimeZone(identifier: $0.timeZoneID) } ?? .current
        let dates = [now] + Self.midnights(after: now, in: zone, count: 2)
        let entries = dates.map { SurfaceEntry(date: $0, snapshot: snapshot, isPlaceholder: false) }
        completion(Timeline(entries: entries, policy: .never))
    }

    static func midnights(after date: Date, in zone: TimeZone, count: Int) -> [Date] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        var result: [Date] = []
        var cursor = date
        for _ in 0..<count {
            guard
                let next = calendar.nextDate(
                    after: cursor, matching: DateComponents(hour: 0, minute: 0, second: 0),
                    matchingPolicy: .nextTime)
            else { break }
            result.append(next)
            cursor = next
        }
        return result
    }
}
