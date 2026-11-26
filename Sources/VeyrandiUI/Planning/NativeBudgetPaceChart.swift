#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBudgetPaceChart: View {
        let pace: NativeBudgetPace
        var showsReadout = true
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                switch pace.state {
                case .ready:
                    if showsReadout { readout }
                    NativeBudgetPacePlot(pace: pace, compact: !showsReadout)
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
                caption: OverviewPresentation.period(pace.period, locale: locale) + " · " + pace.currency.code
            ) {
                parts
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.chart.budgetPace.readout")
        }

        @ViewBuilder private var parts: some View {
            if !hidden {
                if let overBy = pace.overBy {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.circle")
                            .foregroundStyle(OverviewColors(palette: palette).negative).accessibilityHidden(true)
                        Text(verbatim: NativeBudgetPaceText.over(overBy, locale: locale))
                            .accessibilityLabel(
                                Text(verbatim: NativeBudgetPaceText.over(overBy, locale: locale, spoken: true)))
                    }
                    .font(.subheadline).foregroundStyle(Color.primary)
                } else if let remaining = pace.remaining {
                    Text(verbatim: NativeBudgetPaceText.left(remaining, locale: locale))
                        .accessibilityLabel(
                            Text(verbatim: NativeBudgetPaceText.left(remaining, locale: locale, spoken: true))
                        )
                        .font(.subheadline).foregroundStyle(Color.primary)
                }
            }
        }
    }
#endif
