import SwiftUI
import VeyrandiApplication
import WidgetKit

struct UpcomingWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "dev.po4yka.veyrandi.upcoming", intent: SpaceWidgetIntent.self, provider: SurfaceProvider()
        ) { entry in
            SurfaceWidgetView(block: .upcoming, entry: entry) { UpcomingView(page: $0) }
        }
        .configurationDisplayName(Text(verbatim: SystemSurfaceText.current("Upcoming")))
        .description(Text(verbatim: SystemSurfaceText.current("Planned payments in the next 14 days.")))
        #if os(macOS)
            .supportedFamilies([.systemMedium, .systemLarge])
        #else
            .supportedFamilies([.systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular])
        #endif
    }
}

struct UpcomingView: View {
    let page: SurfacePage

    private var text: SystemSurfaceText { page.text }
    private var upcoming: SystemSurfaceUpcoming { page.content.upcoming }
    private var items: [SystemSurfaceUpcoming.Item] { SystemSurfaceDisplay.items(upcoming, on: page.day) }

    var body: some View {
        Group {
            if page.isAccessory {
                #if os(iOS)
                    if let week = SystemSurfaceDisplay.itemsThisWeek(upcoming, on: page.day, firstWeekday: 2) {
                        UpcomingAccessoryView(page: page, week: week)
                    } else {
                        SurfaceEmpty(page: page, block: .upcoming, title: text("Open Veyrandi to update"))
                    }
                #endif
            } else if items.isEmpty && !upcoming.coversNext14Days(on: page.day) {
                SurfaceEmpty(page: page, block: .upcoming, title: text("Open Veyrandi to update"))
            } else if items.isEmpty {
                SurfaceEmpty(
                    page: page, block: .upcoming, title: text("Nothing planned"), caption: text("Next 14 days"),
                    label: text("\(SurfaceBlock.upcoming.name(text)), nothing planned in the next 14 days"))
            } else {
                SurfaceFittedRows(page: page, limit: page.family == .systemLarge ? 6 : 3) {
                    UpcomingLines(page: page, items: items, shown: $0).layout
                }
            }
        }
        .widgetURL(SurfaceBlock.upcoming.link(page.content).url)
    }
}

@MainActor
struct UpcomingLines {
    let page: SurfacePage
    let items: [SystemSurfaceUpcoming.Item]
    let shown: Int

    private var text: SystemSurfaceText { page.text }
    private var upcoming: SystemSurfaceUpcoming { page.content.upcoming }
    private var isLarge: Bool { page.family == .systemLarge }
    private var rows: [SystemSurfaceUpcoming.Item] { Array(items.prefix(shown)) }

    private var fullCoverage: Bool { upcoming.coversNext14Days(on: page.day) }
    private var currentTotal: SystemSurfaceAmount? { page.isStale || !fullCoverage ? nil : upcoming.total }

    private var facts: [String] {
        var facts = [
            isLarge || !fullCoverage
                ? text("Planned through \(text.dayMonth(upcoming.horizonEnd))") : text("Next 14 days")
        ]
        if !isLarge, page.amount(currentTotal) != nil { facts.append(page.space) }
        if rows.count < items.count { facts.append(text("\(rows.count) of \(items.count) items")) }
        return facts
    }

    var layout: some View {
        VStack(alignment: .leading, spacing: 4) {
            let total = isLarge ? nil : page.amount(currentTotal)
            SurfaceHeader(
                block: .upcoming, text: text, trailing: total ?? page.space, trailingIsFigure: total != nil,
                isSensitive: page.isSensitive)
            if isLarge && fullCoverage { SurfaceHero(page: page, amount: currentTotal) }
            SurfaceCaption(text: text, facts: facts, updated: page.updated)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(rows, id: \.id) { item in row(item) }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: page.spoken(label)))
    }

    @ViewBuilder private func row(_ item: SystemSurfaceUpcoming.Item) -> some View {
        let view = SurfaceRow(
            symbol: "calendar", asset: item.icon ?? (item.kind == .subscription ? "refresh-cw" : nil),
            service: item.service.flatMap(NativeServiceCatalog.brand), isPlanned: true,
            name: item.title, detail: detail(item), amount: page.amount(item.amount), isSensitive: page.isSensitive)
        if let link = UpcomingLines.link(item, space: page.content.spaceID) {
            Link(destination: link.url) { view }
        } else {
            view
        }
    }

    static func link(_ item: SystemSurfaceUpcoming.Item, space: UUID) -> SystemSurfaceLink? {
        if let id = item.eventID { return .record(spaceID: space, eventID: id) }
        return item.subscriptionID.map { .subscription(spaceID: space, subscriptionID: $0) }
    }

    private func detail(_ item: SystemSurfaceUpcoming.Item) -> String {
        let dayPhrase = text.weekdayDayMonth(item.date)
        return item.kind == .subscription ? text("\(dayPhrase) · renews") : text("\(dayPhrase) · planned")
    }

    private var label: String {
        let name = SurfaceBlock.upcoming.name(text)
        let end = text.spokenDayMonth(upcoming.horizonEnd)
        let period = fullCoverage ? text("the next 14 days") : text("Planned through \(end)")
        if page.isHidden { return page.hiddenLabel(.upcoming, period: period) }
        let total = currentTotal.map { text.spoken($0) } ?? text("not available")
        let countPhrase = text("\(items.count) items")
        if isLarge {
            if !fullCoverage { return text.clauses([name, page.space, period, countPhrase]) }
            return text("\(name), \(page.space): \(total) planned through \(end), \(countPhrase)")
        }
        let said = rows.map { item in
            text("\(item.title), \(text.spokenDay(item.date)), \(item.amount.map { text.spoken($0) } ?? total)")
        }
        var clauses =
            fullCoverage
            ? [text("\(name), \(page.space): \(total) planned in the next 14 days")]
            : [name, page.space, period, countPhrase]
        clauses.append(said.formatted(.list(type: .and).locale(text.locale)))
        if rows.count < items.count { clauses.append(text("\(rows.count) shown")) }
        return text.clauses(clauses)
    }
}

#if os(iOS)
    struct UpcomingAccessoryView: View {
        let page: SurfacePage

        private var text: SystemSurfaceText { page.text }
        let week: [SystemSurfaceUpcoming.Item]
        private var next: SystemSurfaceUpcoming.Item? {
            SystemSurfaceDisplay.items(page.content.upcoming, on: page.day).first
        }
        private var weekPhrase: String { text("\(week.count) planned this week") }

        var body: some View {
            Group {
                if page.family == .accessoryCircular {
                    VStack(spacing: 0) {
                        SurfaceBlock.upcoming.image.font(VeyrandiTypography.allo(.footnote))
                        Text(verbatim: week.count.formatted(.number.locale(text.locale))).font(
                            VeyrandiTypography.allo(.body, weight: .medium))
                    }
                    .widgetAccentable()
                } else {
                    rectangular
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: page.spoken(label)))
        }

        private var rectangular: some View {
            VStack(alignment: .leading, spacing: 1) {
                Label {
                    Text(verbatim: SurfaceBlock.upcoming.name(text))
                } icon: {
                    SurfaceBlock.upcoming.image
                }
                .font(VeyrandiTypography.allo(.body, weight: .medium))
                if page.disclosure == .shown, let next {
                    HStack(spacing: 4) {
                        Text(verbatim: next.title).lineLimit(1)
                        Spacer(minLength: 2)
                        if let amount = next.amount {
                            Text(verbatim: text.money(amount, precision: .whole)).fixedSize()
                        }
                    }
                    .privacySensitive(page.isSensitive)
                    Text(verbatim: text.weekdayDayMonth(next.date))
                } else {
                    Text(verbatim: weekPhrase)
                    if let next { Text(verbatim: text("Next: \(text.weekdayDayMonth(next.date))")) }
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private var label: String {
            let name = SurfaceBlock.upcoming.name(text)
            if page.family == .accessoryCircular { return text("\(name), \(weekPhrase)") }
            guard let next else { return text("\(name), \(weekPhrase)") }
            let dayPhrase = text.spokenDay(next.date)
            if page.disclosure == .shown {
                let value = next.amount.map { text.spoken($0) } ?? text("not available")
                return text("\(name): \(next.title), \(dayPhrase), \(value)")
            }
            return text("\(name): \(weekPhrase); next on \(dayPhrase)")
        }
    }
#endif
