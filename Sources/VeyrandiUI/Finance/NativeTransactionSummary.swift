#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTransactionSummary: View {
        let count: Int
        let totals: NativeTransactionTotals
        var days: [NativeTransactionDay] = []
        var countOnly = false
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        private struct LifeLine {
            let income: FigureTime
            let expense: FigureTime
            let difference: FigureTime
        }

        private var life: LifeLine? {
            guard figures.showsTime, !days.isEmpty,
                let entries = Self.entries(days.map(\.totals.life), lines: totals.lines),
                let times = figures.times(entries)
            else { return nil }
            return LifeLine(income: times[0], expense: times[1], difference: times[2])
        }

        static func entries(
            _ flows: [NativeLifeTimeFlow?], lines: [NativeTransactionTotals.Line]
        ) -> [FigureEntry]? {
            var income: ExactRational? = .zero
            var expense: ExactRational? = .zero
            for flow in flows {
                guard let flow else { return nil }
                income = NativeLifeTime.sum(income, flow.income)
                expense = NativeLifeTime.sum(expense, flow.expense)
            }
            return [
                FigureEntry(
                    hours: income, money: FigureEntry.sign(of: lines.map { ExactRational($0.income.amount) }),
                    as: .level, estimated: false),
                FigureEntry(
                    hours: expense, money: FigureEntry.sign(of: lines.map { ExactRational($0.expense.amount) }),
                    as: .level, estimated: false),
                FigureEntry(
                    hours: NativeLifeTime.difference(income, expense),
                    money: FigureEntry.sign(of: lines.map { ExactRational($0.difference.amount) }), as: .change,
                    estimated: false),
            ]
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                let countLabel = Text.shell("\(count) records").font(Font.allo(.footnote)).foregroundStyle(
                    Lumen.secondaryInk)
                if hidden || countOnly {
                    countLabel
                } else {
                    let time = life
                    let byCurrency = time == nil && totals.lines.count > 1
                    let title = Text.shell(byCurrency ? "Difference by currency" : "Difference").font(
                        Font.allo(.subheadline))
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline) {
                            title.fixedSize()
                            Spacer(minLength: 4)
                            countLabel.fixedSize()
                        }
                        VStack(alignment: .leading) {
                            title
                            countLabel
                        }
                    }
                    if let time {
                        timeRow(time)
                    } else {
                        ForEach(totals.lines, id: \.self) { line in
                            if line != totals.lines.first { Divider() }
                            row(line)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Text.shell("Matching record summary"))
            .accessibilityValue(spokenValue)
            .accessibilityIdentifier("native.transactions.summary")
        }

        private func timeRow(_ time: LifeLine) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                LumenMoneyText(money: nil, time: time.difference.text)
                VStack(alignment: .leading, spacing: 4) {
                    part("Income", text: time.income.shown, stacked: textSize.isAccessibilitySize)
                    part("Spent", text: time.expense.shown, stacked: textSize.isAccessibilitySize)
                }
                .font(Font.allo(.footnote)).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private func row(_ line: NativeTransactionTotals.Line) -> some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 12) {
                    LumenMoneyText(money: line.difference, signed: true)
                    Spacer(minLength: 8)
                    parts(line, stacked: false).fixedSize()
                }
                VStack(alignment: .leading, spacing: 4) {
                    LumenMoneyText(money: line.difference, signed: true)
                    parts(line, stacked: textSize.isAccessibilitySize)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }

        private func parts(_ line: NativeTransactionTotals.Line, stacked: Bool) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                let localizer = Localizer(locale: locale)
                part("Income", text: localizer.money(line.income, signed: false), stacked: stacked)
                part("Spent", text: localizer.money(line.expense, signed: false), stacked: stacked)
            }
            .font(Font.allo(.footnote)).lineLimit(1)
        }

        @ViewBuilder
        private func part(_ title: LocalizedStringKey, text: String, stacked: Bool) -> some View {
            let label = Text.shell(title).foregroundStyle(Lumen.secondaryInk)
            let value = Text(verbatim: text).monospacedDigit()
            if stacked {
                label
                value.fittedFigure()
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    label
                    Spacer(minLength: 4)
                    value
                }
            }
        }

        private var spokenValue: String {
            let localizer = Localizer(locale: locale)
            let amounts: [String]
            if hidden {
                amounts = []
            } else if let time = life {
                amounts = [
                    localizer("Difference, \(time.difference.spoken)"),
                    localizer("Income, equivalent of \(time.income.spoken)"),
                    localizer("Expense, \(time.expense.spoken)"),
                ]
            } else {
                amounts = totals.lines.map { line in
                    [
                        localizer("Difference") + " " + localizer.spokenMoney(line.difference, signed: true),
                        localizer("Income") + " " + localizer.spokenMoney(line.income),
                        localizer("Spent") + " " + localizer.spokenMoney(line.expense),
                    ].listed(in: locale)
                }
            }
            return ([Localizer(locale: locale)("\(count) records")] + amounts)
                .listed(in: locale)
        }
    }

    #if DEBUG
        extension NativeTransactionTotals {
            static func threeCurrencies() -> Self {
                let sides: [(String, String, Currency)] = [
                    ("1234567.89", "234567.80", .eur), ("0", "150.71", .gel), ("98765.40", "100000", .usd),
                ]
                do {
                    return try .init(
                        lines: sides.map { income, expense, currency in
                            let income = try Money(income, currency: currency)
                            let expense = try Money(expense, currency: currency)
                            return .init(income: income, expense: expense, difference: try income.subtracting(expense))
                        })
                } catch {
                    preconditionFailure("transaction totals preview fixture: \(error)")
                }
            }
        }

        #Preview("Three currencies") {
            NativeTransactionSummary(count: 128, totals: NativeTransactionTotals.threeCurrencies())
                .padding(Lumen.pageMargin)
        }

        #Preview("Three currencies, AX 3") {
            NativeTransactionSummary(count: 128, totals: NativeTransactionTotals.threeCurrencies())
                .padding(Lumen.pageMargin)
                .dynamicTypeSize(.accessibility3)
        }
    #endif
#endif
