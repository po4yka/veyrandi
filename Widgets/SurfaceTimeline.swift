import Foundation
import VeyrandiApplication
import WidgetKit

/// A day and selection. WidgetKit can retain this entry after the app withdraws access.
struct SurfaceEntry: TimelineEntry {
    let date: Date
    #if DEBUG
        var previewSnapshot: SystemSurfaceSnapshot?
    #endif
    /// True for the system placeholder, which draws the layout with redacted figures.
    let isPlaceholder: Bool
    /// What this widget is configured to show.
    var selection = SystemSurfaceSelection()
}

/// Reads the snapshot that the host app wrote. The extension never calculates or invents a value.
///
/// The timeline has the current entry and one entry at each of the next two local midnights, so day counts and the
/// stale caption stay true. The view reads the most recent snapshot when WidgetKit renders each entry.
struct SurfaceProvider<Intent: SurfaceConfigurationIntent>: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SurfaceEntry {
        SurfaceEntry(date: .now, isPlaceholder: true)
    }

    func snapshot(for configuration: Intent, in context: Context) async -> SurfaceEntry {
        return SurfaceEntry(
            date: .now, isPlaceholder: context.isPreview && SystemSurfaceSnapshotReader.read() == nil,
            selection: configuration.selection)
    }

    func timeline(for configuration: Intent, in context: Context) async -> Timeline<SurfaceEntry> {
        let snapshot = SystemSurfaceSnapshotReader.read()
        let now = Date.now
        let zone = snapshot.flatMap { TimeZone(identifier: $0.timeZoneID) } ?? .current
        let dates = [now] + SurfaceMidnights.after(now, in: zone, count: 2)
        let entries = dates.map {
            SurfaceEntry(date: $0, isPlaceholder: false, selection: configuration.selection)
        }
        // The system asks for the next entries at the last midnight, so the day counts stay true when the app
        // is not opened for days.
        return Timeline(entries: entries, policy: .atEnd)
    }
}

enum SurfaceMidnights {
    static func after(_ date: Date, in zone: TimeZone, count: Int) -> [Date] {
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
