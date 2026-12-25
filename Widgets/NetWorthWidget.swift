import SwiftUI
import VeyrandiApplication
import WidgetKit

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
                layout(worth)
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
                SurfaceCaption(
                    text: text, facts: facts(worth), updated: page.updated, isCompact: page.family == .systemSmall
                )
                .privacySensitive(page.isSensitive)
                if page.family == .systemMedium, worth.value?.isEstimated == true {
                    Text(verbatim: text("Estimate")).font(VeyrandiTypography.allo(.footnote)).foregroundStyle(
                        .secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if page.family == .systemMedium, !page.isHidden, worth.trend.compactMap({ $0 }).count > 1 {
                NetWorthTrend(worth: worth, isStale: page.isStale).frame(width: 132, height: 118)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: page.spoken(label(worth))))
    }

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
        if page.isHidden { return page.hiddenLabel(.netWorth, period: page.spokenValuesDay) }
        let value = worth.value.map { text.spoken($0) } ?? text("not available")
        guard let change = worth.change, let since = worth.changeSince else {
            return text("\(name), \(page.space): \(value) as of \(page.spokenValuesDay)")
        }
        let month = text.spokenDayMonth(since)
        let amount = text.spoken(change, signed: true)
        return text(
            "\(name), \(page.space): \(value) as of \(page.spokenValuesDay), \(amount) since \(month)"
        )
    }
}

struct NetWorthTrend: View {
    let worth: SystemSurfaceNetWorth
    let isStale: Bool
    @Environment(\.surfacePalette) private var palette

    var body: some View {
        let available = worth.trend.compactMap { $0 }
        let ceiling = available.max() ?? 1
        let floor = available.min() ?? 0
        GeometryReader { proxy in
            let step = proxy.size.width / CGFloat(max(1, worth.trend.count - 1))
            ForEach(worth.trendRuns, id: \.lowerBound) { run in
                let values = worth.trend[run].compactMap { $0 }
                let frame = CGRect(origin: .zero, size: proxy.size)
                let points = SurfaceLine.points(
                    values, slots: worth.trend.count, ceiling: ceiling, floor: floor, in: frame)
                let current = !isStale && run.upperBound == worth.trend.count
                ZStack(alignment: .topLeading) {
                    SurfaceLine(values: values, slots: worth.trend.count, ceiling: ceiling, floor: floor, closed: true)
                        .fill(.primary.opacity(0.07))
                    SurfaceLine(values: values, slots: worth.trend.count, ceiling: ceiling, floor: floor)
                        .stroke(
                            SystemSurfaceColor.chartNeutral(palette),
                            style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    if let end = points.last {
                        if current {
                            currentMark(end, previous: points.dropLast().last)
                        } else if run.count == 1 {
                            Circle().fill(SystemSurfaceColor.chartNeutral(palette)).frame(width: 4, height: 4)
                                .position(end)
                        }
                    }
                }
                .offset(x: CGFloat(run.lowerBound) * step)
            }
        }
        .padding(8)
    }

    private func currentMark(_ end: CGPoint, previous: CGPoint?) -> some View {
        ZStack {
            if let previous {
                Path { path in
                    path.move(to: previous)
                    path.addLine(to: end)
                }
                .stroke(SystemSurfaceColor.mark(palette), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            }
            Circle().fill(SystemSurfaceColor.mark(palette)).frame(width: 6, height: 6).position(end)
        }
        .widgetAccentable()
    }
}
