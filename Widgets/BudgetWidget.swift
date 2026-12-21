import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation
import WidgetKit

struct BudgetWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "dev.po4yka.veyrandi.budget", intent: BudgetWidgetIntent.self, provider: SurfaceProvider()
        ) { entry in
            SurfaceWidgetView(block: .budget, entry: entry) { BudgetView(page: $0) }
        }
        .configurationDisplayName(Text(verbatim: SystemSurfaceText.current("Budget")))
        .description(Text(verbatim: SystemSurfaceText.current("What remains of the main budget.")))
        #if os(macOS)
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        #else
            .supportedFamilies([
                .systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular,
            ])
        #endif
    }
}

struct BudgetFacts {
    let page: SurfacePage
    let budget: SystemSurfaceBudget

    var text: SystemSurfaceText { page.text }
    var name: String { budget.name }
    var days: Int { SystemSurfaceDisplay.daysLeft(in: budget.period, on: page.day) }
    var month: String { text.monthShort(budget.period.start) }
    var monthName: String { text.monthName(budget.period.start) }
    var daysLeft: String { text("\(days) days left") }
    var spokenDays: String { text("\(days) days") }
    var isOver: Bool { !page.isHidden && budget.isOver == true }
    var overAmount: SystemSurfaceAmount? {
        budget.remaining.flatMap { remaining in
            SystemSurfaceAmount(remaining.money.negated(), isEstimated: remaining.isEstimated)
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

    var paceShare: Double? { page.isHidden || isOver ? nil : budget.paceShare }

    var aheadStatus: String? {
        guard !page.isHidden, !isOver, let ahead = budget.aheadBy else { return nil }
        if page.family == .systemSmall || page.isAccessory { return text("Ahead of pace") }
        if page.family == .systemMedium { return text("Ahead of pace by \(text.money(ahead, precision: .whole))") }
        guard let amount = page.amount(ahead) else { return nil }
        return text("Ahead of even pace by \(amount)")
    }

    var aheadSpoken: String? {
        guard !page.isHidden, !isOver, let ahead = budget.aheadBy else { return nil }
        return text("ahead of even pace by \(text.spoken(ahead))")
    }

    var label: String {
        if page.isHidden { return page.hiddenLabel(.budget, name: name, period: monthName) }
        let unavailable = text("not available")
        if isOver {
            let over = overAmount.map { text.spoken($0) } ?? unavailable
            return text("\(name), \(page.space): over by \(over) in \(monthName), \(spokenDays) left")
        }
        let remaining = budget.remaining.map { text.spoken($0) } ?? unavailable
        let base = text("\(name), \(page.space): \(remaining) remaining in \(monthName), \(spokenDays) left")
        return aheadSpoken.map { text.clauses([base, $0]) } ?? base
    }

    var largeLabel: String {
        let over = page.isHidden ? 0 : budget.envelopes.filter { $0.isOver == true }.count
        return over > 0 ? text.clauses([label, text("\(over) envelopes over")]) : label
    }
}

struct BudgetView: View {
    let page: SurfacePage

    var body: some View {
        Group {
            if let budget = page.content.budget {
                let facts = BudgetFacts(page: page, budget: budget)
                #if os(macOS)
                    BudgetSystemView(facts: facts)
                #else
                    if page.isAccessory {
                        BudgetAccessoryView(facts: facts)
                    } else {
                        BudgetSystemView(facts: facts)
                    }
                #endif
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
                    if envelopes.isEmpty { figures } else { envelopeRows }
                    Spacer(minLength: 0)
                }
            default:
                summary
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text(verbatim: page.spoken(page.family == .systemLarge ? facts.largeLabel : facts.label)))
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 4) {
            SurfaceHeader(
                block: .budget, text: text, title: facts.name,
                trailing: page.family == .systemSmall ? page.spaceInitial : page.space)
            if page.family != .systemLarge { Spacer(minLength: 0) }
            SurfaceHero(page: page, amount: facts.budget.remaining)
            SurfaceCaption(
                text: text, facts: captionFacts, updated: page.updated,
                isCompact: page.family == .systemSmall)
            if page.family == .systemSmall || !showsChart, !page.dropsDetail {
                SurfaceBar(fraction: facts.fraction, isOver: facts.isOver, paceShare: facts.paceShare)
                    .padding(.top, 4)
            }
            if let status = facts.overStatus, !page.dropsDetail {
                SurfaceStatus(
                    symbol: "exclamationmark.circle", text: status, color: SystemSurfaceColor.negative,
                    isSensitive: page.isSensitive)
            } else if let status = facts.aheadStatus, !page.dropsDetail {
                SurfaceStatus(
                    symbol: "exclamationmark.triangle", text: status, color: SystemSurfaceColor.warning,
                    isSensitive: page.isSensitive)
            }
        }
    }

    private var allEnvelopes: [SystemSurfaceBudget.Envelope] {
        page.family == .systemLarge ? facts.budget.envelopes : []
    }

    private var envelopes: [SystemSurfaceBudget.Envelope] { Array(allEnvelopes.prefix(showsChart ? 4 : 6)) }

    private var captionFacts: [String] {
        var parts = [facts.month, text("Remaining"), facts.daysLeft]
        if envelopes.count < allEnvelopes.count {
            parts.append(text("\(envelopes.count) of \(allEnvelopes.count) envelopes"))
        }
        return parts
    }

    private var envelopeRows: some View {
        VStack(spacing: 0) {
            ForEach(envelopes, id: \.id) { BudgetEnvelopeRow(page: page, envelope: $0) }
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

    private var showsChart: Bool { !page.isHidden && !facts.budget.cumulative.isEmpty }
}

struct BudgetEnvelopeRow: View {
    let page: SurfacePage
    let envelope: SystemSurfaceBudget.Envelope

    private var text: SystemSurfaceText { page.text }

    var body: some View {
        HStack(spacing: 8) {
            Text(verbatim: envelope.name).font(Font.allo(.footnote, weight: .medium)).lineLimit(1)
            Spacer(minLength: 4)
            status.font(Font.allo(.footnote, weight: .medium)).monospacedDigit().lineLimit(1).fixedSize()
                .privacySensitive(page.isSensitive)
        }
        .frame(minHeight: 34)
    }

    @ViewBuilder private var status: some View {
        if page.isHidden {
            Text(verbatim: text.mask(currencyCode: page.currency))
        } else if let remaining = envelope.remaining {
            let over = envelope.isOver == true ? remaining.money.negated() : nil
            if let over, let amount = page.amount(SystemSurfaceAmount(over, isEstimated: remaining.isEstimated)) {
                Label {
                    Text(verbatim: text("Over \(amount)"))
                } icon: {
                    Image(systemName: "exclamationmark.circle").foregroundStyle(SystemSurfaceColor.negative)
                }
            } else if let amount = page.amount(remaining) {
                Text(verbatim: text("\(amount) left"))
            }
        } else {
            Text(verbatim: text("Not available")).foregroundStyle(.secondary)
        }
    }
}

struct BudgetPaceChart: View {
    let budget: SystemSurfaceBudget
    @Environment(\.surfacePalette) private var palette

    private var slots: Int { budget.period.start.days(to: budget.period.end) + 1 }
    private var ceiling: Double {
        max(budget.limit?.plotted ?? 0, budget.cumulative.max() ?? 0, budget.evenPace.max() ?? 0, 1)
    }

    var body: some View {
        let line = SurfaceLine(values: budget.cumulative, slots: slots, ceiling: ceiling, floor: 0)
        ZStack {
            if !budget.evenPace.isEmpty {
                SurfaceLine(values: budget.evenPace, slots: slots, ceiling: ceiling, floor: 0)
                    .stroke(.secondary, style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [3, 3]))
            }
            SurfaceLine(values: budget.cumulative, slots: slots, ceiling: ceiling, floor: 0, closed: true)
                .fill(SystemSurfaceColor.chartInk(palette).opacity(0.08))
            line.stroke(
                SystemSurfaceColor.chartInk(palette),
                style: StrokeStyle(lineWidth: 2.25, lineCap: .round, lineJoin: .round))
            GeometryReader { proxy in
                if let end = SurfaceLine.points(
                    budget.cumulative, slots: slots, ceiling: ceiling, floor: 0,
                    in: CGRect(origin: .zero, size: proxy.size)
                ).last {
                    Circle().fill(SystemSurfaceColor.chartInk(palette)).frame(width: 6, height: 6).position(end)
                }
            }
        }
        .widgetAccentable()
        .padding(4)
    }
}
