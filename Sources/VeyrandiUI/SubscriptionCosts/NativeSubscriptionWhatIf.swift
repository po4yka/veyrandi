#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionWhatIfResult: View {
        let result: NativeSubscriptionWhatIf
        let today: FinancialDate?
        @Environment(\.locale) private var locale
        @Figures private var figures
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private var text: NativeSubscriptionCostText {
            .init(locale: locale, figures: figures, today: today)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                NativeWhatIfBar(
                    title: Text.shell("Current plan"), money: result.current,
                    fraction: result.current.isPositive ? 1 : 0, outlined: false, today: today
                )
                .accessibilityIdentifier("native.chart.whatIf.current")
                NativeWhatIfBar(
                    title: Text.shell("What if"), money: result.remaining, fraction: fraction, outlined: true,
                    today: today
                )
                .accessibilityIdentifier("native.chart.whatIf.remaining")
            }
            .padding(.vertical, 4)
            .animation(reduceMotion ? nil : Motion.settle(), value: result)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: text.whatIfLabel(result)))
            .accessibilityIdentifier("native.chart.whatIf")
        }

        private var fraction: Double {
            result.remainingShare.flatMap { OverviewChartGeometry.value(ExactQuantity(value: $0, unit: .scalar)) } ?? 0
        }
    }

    struct NativeSubscriptionWhatIfSaving: View {
        let result: NativeSubscriptionWhatIf
        let today: FinancialDate?
        @Environment(\.locale) private var locale
        @Figures private var figures

        private var text: NativeSubscriptionCostText {
            .init(locale: locale, figures: figures, today: today)
        }

        var body: some View {
            Text(verbatim: text.whatIfHeadline(result)).font(Font.allo(.body, weight: .medium))
                .accessibilityLabel(Text(verbatim: text.whatIfHeadline(result, spoken: true)))
                .accessibilityIdentifier("native.chart.whatIf.saving")
        }
    }

    private struct NativeWhatIfBar: View {
        let title: Text
        let money: Money
        let fraction: Double
        let outlined: Bool
        let today: FinancialDate?
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.dynamicTypeSize) private var textSize
        @Figures private var figures

        private static let height: CGFloat = 12
        private static let outline: CGFloat = 2

        private var colors: OverviewColors { .init(palette: palette) }

        var body: some View {
            let layout = nativePlanRowLayout(textSize)
            VStack(alignment: .leading, spacing: 4) {
                layout {
                    title.font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                    if !textSize.isAccessibilitySize { Spacer(minLength: 12) }
                    OverviewAmount(
                        money: money,
                        time: figures.text(money, on: today, as: .cost, estimated: false))
                }
                track
            }
        }

        private var track: some View {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(colors.ink.opacity(NativeChartStyle.trackOpacity(scheme)))
                    let width = geometry.size.width * min(1, max(0, fraction))
                    if width >= Self.height { bar.frame(width: width) }
                }
            }
            .frame(height: Self.height)
            .accessibilityHidden(true)
        }

        @ViewBuilder private var bar: some View {
            if outlined {
                Capsule().strokeBorder(colors.ink, lineWidth: Self.outline)
            } else {
                Capsule().fill(colors.ink)
            }
        }
    }

    struct NativeSubscriptionWhatIfToggles: View {
        let rows: [NativeSubscriptionPlanRow]
        let today: FinancialDate?
        @Binding var excluded: Set<EntityID<Subscription>>
        @Environment(\.locale) private var locale
        @Figures private var figures

        private var text: NativeSubscriptionCostText {
            .init(locale: locale, figures: figures, today: today)
        }

        var body: some View {
            ForEach(rows) { row in
                Toggle(isOn: binding(for: row.subscriptionID)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: row.name)
                        Text(verbatim: text.amount(row.total)).font(Font.allo(.footnote)).monospacedDigit()
                            .foregroundStyle(OverviewColors.secondaryLabel)
                            .accessibilityLabel(
                                Text(verbatim: text.localized("Planned \(text.spoken(row.total))")))
                    }
                }
                .accessibilityIdentifier("native.chart.whatIf.toggle.\(row.subscriptionID.rawValue.uuidString)")
            }
        }

        private func binding(for id: EntityID<Subscription>) -> Binding<Bool> {
            .init(
                get: { !excluded.contains(id) },
                set: { isOn in
                    if isOn { excluded.remove(id) } else { excluded.insert(id) }
                })
        }
    }
#endif
