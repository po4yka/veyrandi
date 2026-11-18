import SwiftUI
import VeyrandiApplication
import WidgetKit

/// Net worth today, the change since the end of the previous month, and the month-end trend.
struct NetWorthWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "dev.po4yka.veyrandi.networth", intent: SpaceWidgetIntent.self, provider: SurfaceProvider()
        ) { entry in
            SurfaceWidgetView(block: .netWorth, entry: entry) { NetWorthView(page: $0) }
        }
        .configurationDisplayName(Text(verbatim: SystemSurfaceText.current("Net worth")))
        .description(Text(verbatim: SystemSurfaceText.current("Net worth today and its change this month.")))
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct NetWorthView: View {
    let page: SurfacePage

    private var text: SystemSurfaceText { page.text }
    private var name: String { SurfaceBlock.netWorth.name(text) }

    var body: some View {
        Group {
            if let worth = page.content.netWorth {
                if page.isGeneric {
                    let date = text.dayMonth(page.snapshot.day)
                    SurfaceGenericSmall(
                        page: page, block: .netWorth, title: text("As of \(date)"),
                        label: text("\(name), as of \(date), open to view"))
                } else {
                    layout(worth)
                }
            } else {
                SurfaceEmpty(page: page, block: .netWorth, title: text("Not available"))
            }
        }
        .widgetURL(SurfaceBlock.netWorth.link(page.content).url)
    }

    private func layout(_ worth: SystemSurfaceNetWorth) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                SurfaceHeader(
                    block: .netWorth, text: text,
                    trailing: page.family == .systemSmall ? page.spaceInitial : page.space)
                Spacer(minLength: 0)
                SurfaceHero(page: page, amount: worth.value)
                // The caption holds the change, which is an amount.
                SurfaceCaption(
                    text: text, facts: facts(worth), updated: page.updated, isCompact: page.family == .systemSmall
                )
                .privacySensitive(page.isSensitive)
                if page.family == .systemMedium, worth.value?.isEstimated == true {
                    Text(verbatim: text("Estimate")).font(.caption).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if page.family == .systemMedium {
                NetWorthTrend(values: page.isHidden ? [] : worth.trend).frame(width: 132, height: 118)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: page.spoken(label(worth))))
    }

    /// Hidden mode drops the change, which is an amount.
    private func facts(_ worth: SystemSurfaceNetWorth) -> [String] {
        var facts = [page.valuesDay]
        if !page.isHidden, let change = worth.change, let since = worth.changeSince {
            let value = text.money(change, precision: page.precision, signed: true)
            facts.append(text("\(value) since \(text.monthShort(since))"))
        }
        if page.family == .systemSmall, worth.value?.isEstimated == true { facts.append(text("Estimate")) }
        return facts
    }

    private func label(_ worth: SystemSurfaceNetWorth) -> String {
        if page.isHidden { return page.hiddenLabel(.netWorth, period: text("today")) }
        let value = worth.value.map { text.spoken($0) } ?? text("not available")
        guard let change = worth.change, let since = worth.changeSince else {
            return text("\(name), \(page.space): \(value) as of today")
        }
        let month = text.spokenDayMonth(since)
        return text("\(name), \(page.space): \(value) as of today, \(text.spoken(change, signed: true)) since \(month)")
    }
}

/// The month-end trend. Earlier periods use a neutral 1.5 pt line; the current period uses the tint at 2.5 pt with
/// an end dot. No values draws the empty plot area.
struct NetWorthTrend: View {
    let values: [Double]

    private var ceiling: Double { values.max() ?? 1 }
    private var floor: Double { values.min() ?? 0 }

    @Environment(\.surfacePalette) private var palette

    var body: some View {
        if values.count > 1 {
            let earlier = Array(values.dropLast())
            ZStack {
                SurfaceLine(values: values, slots: values.count, ceiling: ceiling, floor: floor, closed: true)
                    .fill(.primary.opacity(0.07))
                SurfaceLine(values: earlier, slots: values.count, ceiling: ceiling, floor: floor)
                    .stroke(
                        SystemSurfaceColor.chartNeutral(palette), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                current
            }
            .padding(8)
        } else {
            RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.4))
        }
    }

    private var current: some View {
        GeometryReader { proxy in
            let points = SurfaceLine.points(
                values, slots: values.count, ceiling: ceiling, floor: floor, in: CGRect(origin: .zero, size: proxy.size)
            )
            if let end = points.last, points.count > 1 {
                Path { path in
                    path.move(to: points[points.count - 2])
                    path.addLine(to: end)
                }
                .stroke(SystemSurfaceColor.tint(palette), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                Circle().fill(SystemSurfaceColor.tint(palette)).frame(width: 6, height: 6).position(end)
            }
        }
        .widgetAccentable()
    }
}
