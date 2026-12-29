import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

struct LifeTimeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "dev.po4yka.veyrandi.lifetime", provider: LifeTimeProvider()) { entry in
            LifeTimeWidgetView(entry: entry)
        }
        .configurationDisplayName(Text(verbatim: SystemSurfaceText.current("Life time")))
        .description(Text(verbatim: SystemSurfaceText.current("The day count and the work time of this month.")))
        .supportedFamilies([.systemSmall, .accessoryRectangular, .accessoryInline])
    }
}

struct LifeTimeEntry: TimelineEntry {
    let date: Date
    let isPlaceholder: Bool
    var isSample = false
    #if DEBUG
        var previewSnapshot: SystemSurfaceSnapshot?
    #endif
}

struct LifeTimeProvider: TimelineProvider {
    typealias Entry = LifeTimeEntry

    func placeholder(in context: TimelineProviderContext) -> LifeTimeEntry {
        LifeTimeEntry(date: .now, isPlaceholder: true)
    }

    func getSnapshot(in context: TimelineProviderContext, completion: @escaping (LifeTimeEntry) -> Void) {
        let sample = context.isPreview && SystemSurfaceSnapshotReader.read() == nil
        completion(LifeTimeEntry(date: .now, isPlaceholder: false, isSample: sample))
    }

    func getTimeline(in context: TimelineProviderContext, completion: @escaping (Timeline<LifeTimeEntry>) -> Void) {
        let snapshot = SystemSurfaceSnapshotReader.read()
        let now = Date.now
        let zone = snapshot.flatMap { DomainTimeZone.zone(for: $0.timeZoneID) } ?? .current
        let dates = [now] + SurfaceMidnights.after(now, in: zone, count: 2)
        completion(Timeline(entries: dates.map { LifeTimeEntry(date: $0, isPlaceholder: false) }, policy: .atEnd))
    }
}

struct LifeTimeWidgetView: View {
    let entry: LifeTimeEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.locale) private var locale

    private var isAccessory: Bool { family != .systemSmall }

    var body: some View {
        let snapshot = snapshot
        content(snapshot)
            .widgetURL(snapshot?.spaces.first.map { SystemSurfaceLink.overview(spaceID: $0.spaceID).url })
            .surfaceBackground(isAccessory: isAccessory)
    }

    private var snapshot: SystemSurfaceSnapshot? {
        #if DEBUG
            if let preview = entry.previewSnapshot { return preview }
        #endif
        if entry.isSample { return SurfaceSample.snapshot(on: entry.date, localeIdentifier: locale.identifier) }
        return entry.isPlaceholder ? nil : SystemSurfaceSnapshotReader.read()
    }

    @ViewBuilder private func content(_ snapshot: SystemSurfaceSnapshot?) -> some View {
        let text = SystemSurfaceText(localeIdentifier: snapshot?.localeIdentifier ?? locale.identifier)
        if entry.isPlaceholder {
            SurfaceNotice(block: .lifeTime, text: text, family: family, kind: .loading)
        } else if let snapshot, snapshot.state == .locked {
            SurfaceNotice(block: .lifeTime, text: text, family: family, kind: .locked)
        } else if let snapshot, snapshot.amountsHidden {
            SurfaceNotice(block: .lifeTime, text: text, family: family, kind: .hidden)
        } else if let snapshot, let values = snapshot.lifeTime {
            LifeTimeValuesView(values: values, day: day(snapshot), text: text, family: family)
        } else if snapshot == nil {
            SurfaceNotice(block: .lifeTime, text: text, family: family, kind: .noSnapshot)
        } else {
            LifeTimeOffView(text: text, family: family)
        }
    }

    private func day(_ snapshot: SystemSurfaceSnapshot) -> FinancialDate {
        let zone = DomainTimeZone.zone(for: snapshot.timeZoneID) ?? .current
        let today = SystemSurfaceDisplay.financialDay(entry.date, timeZone: zone)
        return today.map { max($0, snapshot.day) } ?? snapshot.day
    }
}

struct LifeTimeValuesView: View {
    let values: SystemSurfaceLifeTime
    let day: FinancialDate
    let text: SystemSurfaceText
    let family: WidgetFamily

    private var days: String { values.remaining(on: day).formatted(.number.locale(text.locale)) }

    private var total: String? {
        values.total.map { text.lifeTime($0) }
    }

    private var period: String? {
        values.total.map { text("\(text.range($0.period)), as of \(text.dayMonth($0.asOf))") }
    }

    private var label: String {
        var parts = [text("Life time"), text("Days left: about \(days)")]
        if let total, let period { parts.append(text("Spent this month: \(total) of your life, \(period)")) }
        return text.clauses(parts)
    }

    var body: some View {
        layout
            .privacySensitive(true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: label))
            .accessibilityIdentifier("widget.lifeTime")
    }

    @ViewBuilder private var layout: some View {
        switch family {
        case .accessoryInline:
            Label {
                Text(verbatim: text("Days left: \(days)"))
            } icon: {
                SurfaceBlock.lifeTime.image
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                Label {
                    Text(verbatim: text("Days left: \(days)"))
                } icon: {
                    SurfaceBlock.lifeTime.image
                }
                .font(VeyrandiTypography.allo(.body, weight: .medium))
                .widgetAccentable()
                if let total {
                    Text(verbatim: text("This month: \(total)")).lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(alignment: .leading, spacing: 4) {
                SurfaceHeader(block: .lifeTime, text: text, trailing: nil)
                Spacer(minLength: 0)
                Text(verbatim: "\u{2248}" + days)
                    .font(SystemSurfaceFigure.font(face: "Allo-Bold", size: 34))
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                    .widgetAccentable()
                Text(verbatim: text("days left")).font(VeyrandiTypography.allo(.footnote)).foregroundStyle(.secondary)
                if let total {
                    Text(verbatim: text("This month: \(total)"))
                        .font(VeyrandiTypography.allo(.subheadline, weight: .medium))
                        .lineLimit(1)
                }
                if let total = values.total {
                    Text(verbatim: text("As of \(text.dayMonth(total.asOf))"))
                        .font(VeyrandiTypography.allo(.footnote)).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

struct LifeTimeOffView: View {
    let text: SystemSurfaceText
    let family: WidgetFamily

    var body: some View {
        layout
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: text("\(text("Life time")), turned off")))
    }

    @ViewBuilder private var layout: some View {
        switch family {
        case .accessoryInline:
            Label {
                Text(verbatim: text("Life time"))
            } icon: {
                SurfaceBlock.lifeTime.image
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                Label {
                    Text(verbatim: text("Life time"))
                } icon: {
                    SurfaceBlock.lifeTime.image
                }
                .font(VeyrandiTypography.allo(.body, weight: .medium))
                Text(verbatim: text("Turn on in Veyrandi")).lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(alignment: .leading, spacing: 4) {
                SurfaceHeader(block: .lifeTime, text: text, trailing: nil)
                Spacer(minLength: 4)
                Text(verbatim: text("Turned off")).font(VeyrandiTypography.allo(.body, weight: .medium)).lineLimit(2)
                Text(verbatim: text("Turn on in Veyrandi: Personal facts, Life-time estimate."))
                    .font(VeyrandiTypography.allo(.footnote)).foregroundStyle(.secondary).lineLimit(3)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

extension SystemSurfaceText {
    func lifeTime(_ total: SystemSurfaceLifeTime.Total) -> String {
        let number = total.number.formatted(.number.locale(locale).precision(.fractionLength(0...1)))
        switch total.unit {
        case .minutes: return self("\(number) min")
        case .hours: return self("\(number) h")
        case .days: return self("\(number) wd")
        }
    }
}
