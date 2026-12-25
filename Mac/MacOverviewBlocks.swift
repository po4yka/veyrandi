import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacOverviewBlocks<Card: View>: View {
    let blocks: [DashboardBlock]
    @ViewBuilder let card: (DashboardBlockKind) -> Card
    @Environment(\.dynamicTypeSize) private var textSize

    private var large: Bool { textSize >= .xxLarge }
    private var minimum: CGFloat { large ? 456 : 380 }

    private var starts: [Int] {
        blocks.indices.filter { index in
            index == 0 || !blocks[index].kind.macTile || !blocks[index - 1].kind.macTile
        }
    }

    var body: some View {
        NativeOverviewBlockLayout(
            minimumColumn: textSize.isAccessibilitySize ? .infinity : minimum, spacing: Lumen.cardGap
        ) {
            ForEach(starts.map { ($0, blocks[$0].kind) }, id: \.1) { index, kind in
                if kind.macTile {
                    let group = Array(blocks[index...].prefix { $0.kind.macTile })
                    NativeOverviewTileLayout(
                        minimumWidth: large ? 440 : 180, maximumColumns: 3,
                        singleColumn: textSize.isAccessibilitySize
                    ) {
                        ForEach(group, id: \.kind) { block in card(block.kind) }
                    }
                    .layoutValue(key: NativeOverviewBlockSpans.self, value: true)
                } else {
                    card(kind).layoutValue(key: NativeOverviewBlockSpans.self, value: index == 0)
                }
            }
        }
    }
}

struct MacDifferenceSummary: View {
    let report: MacReport
    let showRecords: MacShowRecords
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Difference").foregroundStyle(.secondary)
            LumenMoneyText(
                money: report.difference, currency: report.request.currency, size: .card,
                estimated: report.incomeEstimated || report.spendingEstimated
            ).accessibilityIdentifier("flowDifference")
            if hidden {
                Text("Amounts are hidden.")
            } else if let data = report.snapshot.report.value, data.flowTotalsComplete {
                sentence(
                    income: data.rows.contains(where: \.income),
                    expense: data.rows.contains { $0.expense || $0.refund }
                ).foregroundStyle(.secondary)
                largest
            }
        }
        .monospacedDigit()
        .frame(maxWidth: 720, alignment: .leading)
    }

    private func money(_ amount: Money?, estimated: Bool = false) -> Text {
        var result = AttributedString(estimated ? "≈\u{00A0}" : "")
        result += LumenFigureParts.parts(
            amount, currency: report.request.currency, hidden: false, signed: false, locale: locale)
        return Text(result).foregroundStyle(.primary)
    }

    private func sentence(income: Bool, expense: Bool) -> Text {
        let earned = money(report.income)
        let spent = money(report.spending)
        switch (income ? report.incomeEstimated : nil, expense ? report.spendingEstimated : nil) {
        case (false, false): return Text("You earned \(earned) and spent \(spent).")
        case (false, true): return Text("You earned \(earned) and spent an estimated \(spent).")
        case (true, false): return Text("You earned an estimated \(earned) and spent \(spent).")
        case (true, true): return Text("You earned an estimated \(earned) and spent an estimated \(spent).")
        case (false, nil): return Text("You earned \(earned) and recorded no expense.")
        case (true, nil): return Text("You earned an estimated \(earned) and recorded no expense.")
        case (nil, false): return Text("You recorded no income and spent \(spent).")
        case (nil, true): return Text("You recorded no income and spent an estimated \(spent).")
        case (nil, nil): return Text("No records in this period")
        }
    }

    @ViewBuilder private var largest: some View {
        let categories = report.snapshot.categories
        if categories.count > 1, categories.allSatisfy(\.complete), let first = categories.first,
            first.amount.value.isPositive, let amount = first.amount.quantizedMoney?.money
        {
            let ties = categories.filter { $0.amount.value == first.amount.value }
            let figure = money(amount, estimated: ties.contains(where: \.isEstimated))
            Button {
                showRecords(
                    ties.flatMap(\.eventIDs), name: ties.count == 1 ? first.macName : nil,
                    period: report.snapshot.query.period)
            } label: {
                if ties.count == 1 {
                    Text("The largest share went to \(name(first)), \(figure).")
                } else if ties.count == 2 {
                    Text("\(name(first)) and \(name(ties[1])) share the largest amount, \(figure) each.")
                } else {
                    let count = Text("\(ties.count) categories").foregroundStyle(.primary)
                    Text("\(count) share the largest amount, \(figure) each.")
                }
            }.buttonStyle(.plain).foregroundStyle(.secondary)
        }
    }

    private func name(_ category: NativeOverviewCategory) -> Text {
        let value = category.name ?? String(localized: LocalizedStringResource("No category", locale: locale))
        return Text(verbatim: value).foregroundStyle(.primary).underline()
    }
}
