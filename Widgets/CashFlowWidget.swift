import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

/// Recorded flow of the month: the difference, income, expense, weekly expense, and the largest categories.
struct CashFlowWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "dev.po4yka.veyrandi.cashflow", intent: CashFlowWidgetIntent.self, provider: SurfaceProvider()
        ) { entry in
            SurfaceWidgetView(block: .cashFlow, entry: entry) { CashFlowView(page: $0) }
        }
        .configurationDisplayName(Text(verbatim: SystemSurfaceText.current("Cash flow")))
        .description(Text(verbatim: SystemSurfaceText.current("The difference of the month, with income and expense.")))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct CashFlowView: View {
    let page: SurfacePage

    private var text: SystemSurfaceText { page.text }

    var body: some View {
        Group {
            if let flow = page.content.cashFlow {
                if page.isGeneric {
                    let date = text.dayMonth(page.snapshot.day)
                    let name = SurfaceBlock.cashFlow.name(text)
                    let month = text.monthName(flow.period.start)
                    SurfaceGenericSmall(
                        page: page, block: .cashFlow, title: text("As of \(date)"),
                        period: text.monthShort(flow.period.start),
                        label: text("\(name), \(month), as of \(date), open to view"))
                } else {
                    layout(flow)
                }
            } else {
                SurfaceEmpty(page: page, block: .cashFlow, title: text("No records yet"))
            }
        }
        .widgetURL(SurfaceBlock.cashFlow.link(page.content).url)
    }

    @ViewBuilder private func layout(_ flow: SystemSurfaceCashFlow) -> some View {
        let lines = CashFlowLines(page: page, flow: flow)
        Group {
            switch page.family {
            case .systemMedium:
                HStack(alignment: .top, spacing: 12) {
                    lines.summary.frame(maxWidth: .infinity, alignment: .leading)
                    lines.weeks(labels: false).frame(width: 140)
                }
            case .systemLarge:
                VStack(alignment: .leading, spacing: 10) {
                    lines.summary
                    lines.weeks(labels: true).frame(height: 70)
                    lines.categories
                }
            default:
                lines.summary
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: page.spoken(lines.label)))
    }
}

/// The parts of the ready Cash flow layout.
@MainActor
struct CashFlowLines {
    let page: SurfacePage
    let flow: SystemSurfaceCashFlow

    private var text: SystemSurfaceText { page.text }
    private var name: String { SurfaceBlock.cashFlow.name(text) }
    private var month: String { text.monthShort(flow.period.start) }
    private var shownCategories: [SystemSurfaceCashFlow.Category] { Array(flow.categories.prefix(3)) }
    private var otherCategories: [SystemSurfaceCashFlow.Category] { Array(flow.categories.dropFirst(3)) }

    var summary: some View {
        VStack(alignment: .leading, spacing: 4) {
            SurfaceHeader(
                block: .cashFlow, text: text, trailing: page.family == .systemSmall ? page.spaceInitial : page.space)
            Spacer(minLength: 0)
            SurfaceHero(page: page, amount: flow.difference, signed: true)
            SurfaceCaption(
                text: text, facts: [month, text("Difference")], updated: page.updated,
                isCompact: page.family == .systemSmall)
            if !page.dropsDetail {
                HStack(spacing: 12) {
                    SurfaceFigurePair(
                        label: text("Income"), value: page.amount(flow.income) ?? text("Not available"),
                        isSensitive: page.isSensitive)
                    SurfaceFigurePair(
                        label: text("Expense"), value: page.amount(flow.expense) ?? text("Not available"),
                        isSensitive: page.isSensitive)
                }
            }
        }
    }

    func weeks(labels: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if !labels {
                // The legend does not fit one line of the 140 pt column, so the income key takes its own line.
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: text("Weekly expense totals")).lineLimit(1).minimumScaleFactor(0.85)
                    if !page.isHidden {
                        HStack(spacing: 4) {
                            Circle().fill(SystemSurfaceColor.positive).frame(width: 5, height: 5)
                            Text(verbatim: text("income")).lineLimit(1)
                        }
                    }
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            SurfaceWeekColumns(weeks: flow.weeks, text: text, showsLabels: labels)
        }
    }

    var categories: some View {
        VStack(alignment: .leading, spacing: 2) {
            SurfaceShareStrip(values: page.isHidden ? [] : stripValues)
                .padding(.bottom, 4)
            ForEach(Array(shownCategories.enumerated()), id: \.offset) { _, category in
                SurfaceRow(
                    symbol: "circle.grid.2x2",
                    asset: category.icon ?? (category.categoryID == nil ? "circle-dashed" : "tag"),
                    name: category.name ?? text("Uncategorized"), detail: nil,
                    amount: page.amount(category.amount), isSensitive: page.isSensitive)
            }
            if !otherCategories.isEmpty {
                SurfaceRow(
                    symbol: "ellipsis", name: text("Other"), detail: text("\(otherCategories.count) categories"),
                    amount: page.amount(SurfaceSum.total(otherCategories.map(\.amount))),
                    isSensitive: page.isSensitive)
            }
        }
    }

    private var stripValues: [Double] {
        let top = shownCategories.compactMap { $0.amount?.plotted }
        let other = otherCategories.compactMap { $0.amount?.plotted }.reduce(0, +)
        return other > 0 ? top + [other] : top
    }

    var label: String {
        let period = text.monthName(flow.period.start)
        if page.isHidden { return page.hiddenLabel(.cashFlow, period: period) }
        let unavailable = text("not available")
        let difference = flow.difference.map { text.spoken($0, signed: true) } ?? unavailable
        if page.family == .systemLarge, let top = flow.categories.first {
            let value = top.amount.map { text.spoken($0) } ?? unavailable
            let category = top.name ?? text("Uncategorized")
            let head = text("\(name), \(page.space): difference \(difference) in \(period)")
            return text("\(head); the largest category is \(category), \(value)")
        }
        let income = flow.income.map { text.spoken($0) } ?? unavailable
        let expense = flow.expense.map { text.spoken($0) } ?? unavailable
        let head = text(
            "\(name), \(page.space): difference \(difference) in \(period), income \(income), expense \(expense)")
        guard page.family == .systemMedium else { return head }
        let incomeWeeks = flow.weeks.filter(\.hasIncome).count
        return text.clauses([head, text("weekly totals of recorded expense, income in \(incomeWeeks) weeks")])
    }
}
