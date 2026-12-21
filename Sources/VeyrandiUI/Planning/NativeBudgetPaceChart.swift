#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeBudgetPaceChart: View {
        let pace: NativeBudgetPace
        let today: FinancialDate?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Figures private var figures

        private var hours: NativeBudgetPaceHours? {
            NativeBudgetPaceHours(pace: pace, figures: figures, today: today)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                switch pace.state {
                case .ready:
                    readout
                    NativeBudgetPacePlot(pace: pace, today: today)
                case .incomplete:
                    Text.shell("Budget source inputs are incomplete.").foregroundStyle(Color.primary)
                case .unavailable:
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            }
        }

        private var readout: some View {
            NativeChartReadout(
                label: Text.shell("Spent"), money: pace.spent?.money, estimated: pace.spent?.isEstimated ?? false,
                time: hours.flatMap {
                    figures.text(
                        FigureEntry(
                            hours: $0.time.spent, money: pace.spent?.exact.value, as: .level,
                            estimated: pace.spent?.isEstimated == true))
                },
                caption: OverviewPresentation.period(pace.period, locale: locale)
                    + (hours == nil ? " · " + pace.currency.code : "")
            ) {
                parts
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.chart.budgetPace.readout")
        }

        @ViewBuilder private var parts: some View {
            if !hidden {
                if let hours {
                    timeParts(hours)
                } else if let overBy = pace.overBy {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.circle")
                            .foregroundStyle(OverviewColors(palette: palette).negative).accessibilityHidden(true)
                        Text(verbatim: NativeBudgetPaceText.over(overBy, locale: locale))
                            .accessibilityLabel(
                                Text(verbatim: NativeBudgetPaceText.over(overBy, locale: locale, spoken: true)))
                    }
                    .font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
                } else if let remaining = pace.remaining {
                    Text(verbatim: NativeBudgetPaceText.left(remaining, locale: locale))
                        .accessibilityLabel(
                            Text(verbatim: NativeBudgetPaceText.left(remaining, locale: locale, spoken: true))
                        )
                        .font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
                }
            }
        }

        @ViewBuilder private func timeParts(_ hours: NativeBudgetPaceHours) -> some View {
            if let text = NativeBudgetPaceText.status(
                hours.time.left,
                money: NativeBudgetPaceText.signed(pace.overBy ?? pace.remaining, over: pace.overBy != nil),
                estimated: (pace.overBy ?? pace.remaining)?.isEstimated == true, figures: figures)
            {
                HStack(spacing: 8) {
                    if hours.time.left?.isNegative == true {
                        Image(systemName: "exclamationmark.circle")
                            .foregroundStyle(OverviewColors(palette: palette).negative).accessibilityHidden(true)
                    }
                    Text(verbatim: text.shown).accessibilityLabel(Text(verbatim: text.spoken))
                }
                .font(Font.allo(.subheadline)).foregroundStyle(Color.primary)
            }
        }
    }
#endif
