import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

/// The main budget: what remains, the days left, and the cumulative spending of the period.
///
/// The domain defines no even pace, so the widget draws no pace tick and shows no "Ahead of pace" status.
struct BudgetWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "dev.po4yka.veyrandi.budget", provider: SurfaceProvider()) { entry in
            SurfaceWidgetView(block: .budget, entry: entry) { BudgetView(page: $0) }
        }
        .configurationDisplayName(Text(verbatim: SystemSurfaceText.current("Budget")))
        .description(Text(verbatim: SystemSurfaceText.current("What remains of the main budget.")))
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular,
        ])
    }
}

/// Facts and labels of the main budget for one entry.
struct BudgetFacts {
    let page: SurfacePage
    let budget: SystemSurfaceBudget

    var text: SystemSurfaceText { page.text }
    var name: String { SurfaceBlock.budget.name(text) }
    var days: Int { SystemSurfaceDisplay.daysLeft(in: budget.period, on: page.day) }
    var month: String { text.monthShort(budget.period.start) }
    var monthName: String { text.monthName(budget.period.start) }
    var daysLeft: String { text("\(days) days left") }
    var spokenDays: String { text("\(days) days") }
    /// Hidden mode removes the over status, so a hidden budget is never over.
    var isOver: Bool { !page.isHidden && budget.isOver == true }
    /// What is over, as a positive amount.
    var overAmount: SystemSurfaceAmount? {
        budget.remaining.flatMap { remaining in
            (try? remaining.money.negated()).map { SystemSurfaceAmount($0, isEstimated: remaining.isEstimated) }
        }
    }

    var fraction: Double? {
        guard !page.isHidden, let spent = budget.spent?.plotted, let limit = budget.limit?.plotted, limit > 0
        else { return nil }
        return spent / limit
    }

    var overStatus: String? {
        guard isOver, let over = page.amount(overAmount) else { return nil }
        return text("Over \(over)")
    }

    /// The label of a home screen widget.
    var label: String {
        if page.isHidden { return page.hiddenLabel(.budget, period: monthName) }
        if page.isGeneric { return text("\(name), \(monthName), \(spokenDays) left") }
        let unavailable = text("not available")
        if isOver {
            let over = overAmount.map { text.spoken($0) } ?? unavailable
            return text("\(name), \(page.space): over by \(over) in \(monthName), \(spokenDays) left")
        }
        let remaining = budget.remaining.map { text.spoken($0) } ?? unavailable
        return text("\(name), \(page.space): \(remaining) remaining in \(monthName), \(spokenDays) left")
    }
}

struct BudgetView: View {
    let page: SurfacePage

    var body: some View {
        Group {
            if let budget = page.content.budget {
                let facts = BudgetFacts(page: page, budget: budget)
                if page.isAccessory {
                    BudgetAccessoryView(facts: facts)
                } else if page.isGeneric {
                    SurfaceGenericSmall(
                        page: page, block: .budget, title: facts.daysLeft, period: facts.month, label: facts.label)
                } else {
                    BudgetSystemView(facts: facts)
                }
            } else {
                SurfaceEmpty(page: page, block: .budget, title: page.text("No budget"))
            }
        }
        .widgetURL(SurfaceBlock.budget.link(page.content).url)
    }
}

struct BudgetSystemView: View {
    let facts: BudgetFacts

    private var page: SurfacePage { facts.page }
    private var text: SystemSurfaceText { facts.text }

    var body: some View {
        Group {
            switch page.family {
            case .systemMedium:
                HStack(alignment: .top, spacing: 12) {
                    summary.frame(maxWidth: .infinity, alignment: .leading)
                    if showsChart { BudgetPaceChart(budget: facts.budget).frame(width: 132, height: 118) }
                }
            case .systemLarge:
                VStack(alignment: .leading, spacing: 10) {
                    summary
                    if showsChart { BudgetPaceChart(budget: facts.budget).frame(height: 96) }
                    figures
                    Spacer(minLength: 0)
                }
            default:
                summary
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: page.spoken(facts.label)))
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 4) {
            SurfaceHeader(
                block: .budget, text: text, trailing: page.family == .systemSmall ? page.spaceInitial : page.space)
            // The large layout lists its parts from the top; the smaller ones keep the figure near the bottom.
            if page.family != .systemLarge { Spacer(minLength: 0) }
            SurfaceHero(page: page, amount: facts.budget.remaining)
            SurfaceCaption(
                text: text, facts: [facts.month, text("Remaining"), facts.daysLeft], updated: page.updated,
                isCompact: page.family == .systemSmall)
            // Without a chart (hidden mode, or no spending yet) the medium and large layouts keep the bar track.
            if page.family == .systemSmall || !showsChart, !page.dropsDetail {
                SurfaceBar(fraction: facts.fraction, isOver: facts.isOver).padding(.top, 2)
            }
            if let status = facts.overStatus, !page.dropsDetail {
                SurfaceStatus(
                    symbol: "exclamationmark.circle", text: status, color: SystemSurfaceColor.negative,
                    isSensitive: page.isSensitive)
            }
        }
    }

    private var figures: some View {
        HStack(spacing: 12) {
            SurfaceFigurePair(
                label: text("Spent"), value: page.amount(facts.budget.spent) ?? text("Not available"),
                isSensitive: page.isSensitive)
            SurfaceFigurePair(
                label: text("Limit"), value: page.amount(facts.budget.limit) ?? text("Not available"),
                isSensitive: page.isSensitive)
        }
    }

    /// Hidden mode draws no pace chart: an empty chart area would read as a value.
    private var showsChart: Bool { !page.isHidden && !facts.budget.cumulative.isEmpty }
}

/// The cumulative spending of the period: a line with a light fill and an end dot. The domain reaches the
/// overspend. There is no even-pace line, because the domain defines no even pace.
struct BudgetPaceChart: View {
    let budget: SystemSurfaceBudget

    private var slots: Int { budget.period.start.days(to: budget.period.end) + 1 }
    private var ceiling: Double { max(budget.limit?.plotted ?? 0, budget.cumulative.max() ?? 0, 1) }

    var body: some View {
        let line = SurfaceLine(values: budget.cumulative, slots: slots, ceiling: ceiling, floor: 0)
        ZStack {
            SurfaceLine(values: budget.cumulative, slots: slots, ceiling: ceiling, floor: 0, closed: true)
                .fill(.primary.opacity(0.08))
            line.stroke(.primary, style: StrokeStyle(lineWidth: 2.25, lineCap: .round, lineJoin: .round))
            GeometryReader { proxy in
                if let end = SurfaceLine.points(
                    budget.cumulative, slots: slots, ceiling: ceiling, floor: 0,
                    in: CGRect(origin: .zero, size: proxy.size)
                ).last {
                    Circle().fill(.primary).frame(width: 6, height: 6).position(end)
                }
            }
        }
        .widgetAccentable()
        .padding(4)
    }
}
