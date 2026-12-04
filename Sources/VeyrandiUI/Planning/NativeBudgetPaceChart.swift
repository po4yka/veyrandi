#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBudgetPaceChart: View {
        let pace: NativeBudgetPace
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Figures private var figures

        private var hours: NativeBudgetPaceHours? { NativeBudgetPaceHours(pace: pace, basis: figures.basis) }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                switch pace.state {
                case .ready:
                    readout
                    NativeBudgetPacePlot(pace: pace)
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
                time: hours.flatMap { figures.text(NativeFigure(.hours($0.time.spent), as: .level)) },
                caption: OverviewPresentation.period(pace.period, locale: locale) + " · " + pace.currency.code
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

        @ViewBuilder private func timeParts(_ hours: NativeBudgetPaceHours) -> some View {
            if let left = hours.time.left {
                let isOver = left.isNegative
                let magnitude = isOver ? NativeLifeTime.difference(.zero, left) : left
                if let text = figures.text(NativeFigure(.hours(magnitude), as: .level)) {
                    let localizer = Localizer(locale: locale)
                    HStack(spacing: 6) {
                        if isOver {
                            Image(systemName: "exclamationmark.circle")
                                .foregroundStyle(OverviewColors(palette: palette).negative).accessibilityHidden(true)
                        }
                        Text(verbatim: isOver ? localizer("Over \(text.shown)") : localizer("\(text.shown) left"))
                            .accessibilityLabel(
                                Text(
                                    verbatim: isOver
                                        ? localizer("Over \(text.spoken)") : localizer("\(text.spoken) left")))
                    }
                    .font(.subheadline).foregroundStyle(Color.primary)
                }
            }
        }
    }
#endif
