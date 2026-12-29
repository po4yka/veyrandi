import Foundation
import VeyrandiApplication
import WidgetKit

struct SurfaceEntry: TimelineEntry {
    let date: Date
    var isSample = false
    #if DEBUG
        var previewSnapshot: SystemSurfaceSnapshot?
    #endif
    let isPlaceholder: Bool
    var selection = SystemSurfaceSelection()
}

struct SurfaceProvider<Intent: SurfaceConfigurationIntent>: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SurfaceEntry {
        SurfaceEntry(date: .now, isPlaceholder: true)
    }

    func snapshot(for configuration: Intent, in context: Context) async -> SurfaceEntry {
        SurfaceEntry(
            date: .now, isSample: context.isPreview && SystemSurfaceSnapshotReader.read() == nil, isPlaceholder: false,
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
