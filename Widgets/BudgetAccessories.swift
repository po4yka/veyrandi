import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

/// The Budget accessories on the Lock Screen. Generic output and hidden mode show the days left only.
struct BudgetAccessoryView: View {
    let facts: BudgetFacts

    private var page: SurfacePage { facts.page }
    private var text: SystemSurfaceText { facts.text }
    private var showsAmounts: Bool { page.disclosure == .shown && facts.budget.remaining != nil }

    var body: some View {
        Group {
            switch page.family {
            case .accessoryInline: inline
            case .accessoryCircular: circular
            default: rectangular
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: page.spoken(label)))
    }

    /// "{v} left · 6 days" or "{v} over · 6 days".
    private var amountLine: String? {
        guard showsAmounts else { return nil }
        let daysPhrase = text("\(facts.days) days")
        if facts.isOver, let over = page.amount(facts.overAmount) { return text("\(over) over · \(daysPhrase)") }
        return page.amount(facts.budget.remaining).map { text("\($0) left · \(daysPhrase)") }
    }

    private var inline: some View {
        Label {
            Text(verbatim: amountLine.map { text("Budget \($0)") } ?? text("Budget · \(facts.daysLeft)"))
        } icon: {
            Image(systemName: "chart.pie")
        }
        .privacySensitive(page.isSensitive)
    }

    @ViewBuilder private var circular: some View {
        if showsAmounts, let remaining = facts.budget.remaining {
            let limit = facts.budget.limit?.plotted ?? 0
            let value = limit > 0 ? min(max(remaining.plotted, 0) / limit, 1) : 0
            Gauge(value: value) {
                Image(systemName: "chart.pie")
            } currentValueLabel: {
                Text(verbatim: text.money(remaining, precision: .whole)).minimumScaleFactor(0.5)
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .widgetAccentable()
            .privacySensitive(page.isSensitive)
        } else {
            let total = facts.budget.period.start.days(to: facts.budget.period.end) + 1
            Gauge(value: Double(max(total - facts.days, 0)), in: 0...Double(max(total, 1))) {
                Image(systemName: "chart.pie")
            } currentValueLabel: {
                Text(verbatim: text("\(facts.days) d"))
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .widgetAccentable()
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            Label {
                Text(verbatim: text("Budget · \(facts.month)"))
            } icon: {
                Image(systemName: "chart.pie")
            }
            .font(.headline)
            if let amountLine {
                Text(verbatim: amountLine).privacySensitive(page.isSensitive)
                if facts.isOver {
                    Label {
                        Text(verbatim: text("Over budget"))
                    } icon: {
                        Image(systemName: "exclamationmark.circle")
                    }
                    .privacySensitive(page.isSensitive)
                } else if let ahead = facts.aheadStatus {
                    Label {
                        Text(verbatim: ahead)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle")
                    }
                    .privacySensitive(page.isSensitive)
                } else {
                    SurfaceBar(fraction: facts.fraction, height: 5, paceShare: facts.paceShare)
                        .privacySensitive(page.isSensitive)
                }
            } else {
                Text(verbatim: facts.daysLeft)
            }
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var label: String {
        let name = SurfaceBlock.budget.name(text)
        let daysPhrase = facts.spokenDays
        let month = facts.monthName
        guard showsAmounts, let remaining = facts.budget.remaining else {
            if page.isHidden { return text("\(name), \(month), \(daysPhrase) left, amounts hidden") }
            return text("\(name), \(month), \(daysPhrase) left")
        }
        if facts.isOver, let over = facts.overAmount {
            return text("\(name), over by \(text.spoken(over)) in \(month), \(daysPhrase) left")
        }
        let base = text("\(name), \(text.spoken(remaining)) remaining in \(month), \(daysPhrase) left")
        return facts.aheadSpoken.map { text.clauses([base, $0]) } ?? base
    }
}
