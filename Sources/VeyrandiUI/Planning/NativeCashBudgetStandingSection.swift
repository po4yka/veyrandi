#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCashBudgetStandingSection: View {
        let plan: BudgetPlan
        let evaluation: NativeBudgetEvaluation?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Figures private var figures
        @State private var addingRate = false

        private var standing: NativeCashBudgetStanding {
            .init(
                plan: plan, results: evaluation?.calculation.value,
                today: ledger.financialDay(referenceDate) ?? plan.schedule.anchor, funding: evaluation?.funding)
        }

        var body: some View {
            Section {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if let figure = standing.figure {
                    headline(figure)
                    if let setAside = amount(standing.setAside), let spent = amount(standing.spent) {
                        Text.shell("Set aside \(setAside), spent \(spent)")
                            .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                            .accessibilityIdentifier("native.budget.cash.standing.detail")
                    }
                } else if standing.missingRates.isEmpty {
                    Text.shell("Budget source inputs are incomplete.")
                }
                if !hidden {
                    ForEach(standing.otherCurrencies, id: \.money.currency) { otherCurrency($0) }
                }
                if !standing.missingRates.isEmpty {
                    rateNotice
                }
            }
            .sheet(isPresented: $addingRate) {
                NativeOverviewCurrencySheet(addRate: true, sources: standing.missingRates.map(\.code))
            }
        }

        private func headline(_ figure: NativeCashBudgetStanding.Figure) -> some View {
            let (quantity, over): (ExactQuantity, Bool) =
                switch figure {
                case .left(let value): (value, false)
                case .over(let value): (value, true)
                }
            let text = status(quantity, over: over)
            return HStack(spacing: 4) {
                if over {
                    Image(systemName: "exclamationmark.circle")
                        .foregroundStyle(OverviewColors(palette: palette).negative).accessibilityHidden(true)
                }
                Text(verbatim: text?.shown ?? Localizer(locale: locale)("Unavailable"))
                    .font(Font.allo(.body, weight: .medium)).monospacedDigit()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: text?.spoken ?? Localizer(locale: locale)("Unavailable")))
            .accessibilityIdentifier(over ? "native.budget.cash.standing.over" : "native.budget.cash.standing.left")
        }

        private func otherCurrency(_ row: NativeCashBudgetStanding.OtherCurrency) -> some View {
            let money = Localizer(locale: locale).money(row.money)
            return VStack(alignment: .leading, spacing: 4) {
                if let counted = row.counted.flatMap(NativeMoneyDisplay.displayAmountIfAvailable)
                    .map({ "≈\u{00A0}" + Localizer(locale: locale).money($0.money) })
                {
                    Text.shell("\(money) counted as \(counted)")
                    if let rate = row.rate {
                        let number = rate.rate.canonicalString.replacingOccurrences(
                            of: ".", with: locale.decimalSeparator ?? ".")
                        Text(verbatim: "1 \(rate.pair.source.code) = \(number) \(rate.pair.destination.code)")
                            .foregroundStyle(Lumen.secondaryInk)
                    }
                } else {
                    Text.shell("\(money) not counted")
                }
            }
            .font(Font.allo(.subheadline)).monospacedDigit().fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.budget.cash.standing.other.\(row.money.currency.code)")
        }

        private var rateNotice: some View {
            VStack(alignment: .leading, spacing: 8) {
                let codes = ListFormatter.localizedString(byJoining: standing.missingRates.map(\.code))
                Text.shell("No rate for \(codes). Add a rate to count this money.")
                    .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("native.budget.cash.standing.missingRates")
                Button {
                    addingRate = true
                } label: {
                    Text.shell("Add rate")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.budget.cash.standing.addRate")
                .nativeWriteControl()
            }
        }

        private func amount(_ quantity: ExactQuantity?) -> String? {
            guard let projection = quantity.flatMap(NativeMoneyDisplay.displayAmountIfAvailable) else { return nil }
            return mark(projection) + Localizer(locale: locale).money(projection.money)
        }

        private func estimated(_ projection: QuantizedMoney) -> Bool {
            standing.isConverted || projection.quantization.wasRounded
        }

        private func mark(_ projection: QuantizedMoney) -> String { estimated(projection) ? "≈\u{00A0}" : "" }

        private func status(_ quantity: ExactQuantity, over: Bool) -> (shown: String, spoken: String)? {
            guard let projection = NativeMoneyDisplay.displayAmountIfAvailable(quantity) else { return nil }
            let localizer = Localizer(locale: locale)
            let plain = mark(projection) + localizer.money(projection.money)
            let today = ledger.financialDay(referenceDate)
            let time = figures.text(projection.money, on: today, as: .level, estimated: estimated(projection))
            let shown = time?.shown ?? plain, spoken = time?.spoken ?? plain
            return over
                ? (localizer("Over \(shown)"), localizer("Over \(spoken)"))
                : (localizer("\(shown) left"), localizer("\(spoken) left"))
        }
    }
#endif
