import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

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
                layout(flow)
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
                SurfaceFittedRows(page: page, limit: 3) { shown in
                    VStack(alignment: .leading, spacing: 10) {
                        lines.summary
                        lines.weeks(labels: true).frame(height: 70)
                        lines.categories(shown)
                    }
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

@MainActor
struct CashFlowLines {
    let page: SurfacePage
    let flow: SystemSurfaceCashFlow

    private var text: SystemSurfaceText { page.text }
    private var name: String { SurfaceBlock.cashFlow.name(text) }
    private var month: String { text.monthShort(flow.period.start) }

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
                        label: text("Spent"), value: page.amount(flow.expense) ?? text("Not available"),
                        isSensitive: page.isSensitive)
                }
            }
        }
    }

    func weeks(labels: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if !labels {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: text("Weekly expense totals")).lineLimit(1).minimumScaleFactor(0.85)
                    if !page.isHidden {
                        HStack(spacing: 4) {
                            Circle().fill(SystemSurfaceColor.positive).frame(width: 5, height: 5)
                            Text(verbatim: text("income")).lineLimit(1)
                        }
                    }
                }
                .font(VeyrandiTypography.allo(.footnote))
                .foregroundStyle(.secondary)
            }
            SurfaceWeekColumns(weeks: flow.weeks, text: text, showsLabels: labels)
        }
    }

    func categories(_ shown: Int) -> some View {
        let top = Array(flow.categories.prefix(shown))
        let other = Array(flow.categories.dropFirst(shown))
        return VStack(alignment: .leading, spacing: 2) {
            SurfaceShareStrip(values: page.isHidden ? [] : stripValues(top: top, other: other))
                .padding(.bottom, 4)
            ForEach(Array(top.enumerated()), id: \.offset) { _, category in
                SurfaceRow(
                    symbol: "circle.grid.2x2",
                    asset: category.icon ?? (category.categoryID == nil ? "circle-question-mark" : "tag"),
                    name: category.name ?? text("No category"), detail: nil,
                    amount: page.amount(category.amount), isSensitive: page.isSensitive)
            }
            if !other.isEmpty {
                SurfaceRow(
                    symbol: "ellipsis", name: text("Other"), detail: text("\(other.count) categories"),
                    amount: page.amount(SurfaceSum.total(other.map(\.amount))),
                    isSensitive: page.isSensitive)
            }
        }
    }

    private func stripValues(
        top: [SystemSurfaceCashFlow.Category], other: [SystemSurfaceCashFlow.Category]
    ) -> [Double] {
        let rest = other.compactMap { $0.amount?.plotted }.reduce(0, +)
        return top.compactMap { $0.amount?.plotted } + (rest > 0 ? [rest] : [])
    }

    var label: String {
        let period = text.monthName(flow.period.start)
        if page.isHidden { return page.hiddenLabel(.cashFlow, period: period) }
        let unavailable = text("not available")
        let difference = flow.difference.map { text.spoken($0, signed: true) } ?? unavailable
        if page.family == .systemLarge, let top = flow.categories.first {
            let value = top.amount.map { text.spoken($0) } ?? unavailable
            let category = top.name ?? text("No category")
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
