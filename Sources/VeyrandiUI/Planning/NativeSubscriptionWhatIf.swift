#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeSubscriptionWhatIfResult: View {
        let result: NativeSubscriptionWhatIf
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private var text: NativeSubscriptionCostText {
            .init(locale: locale, figures: figures, today: NativeFinancialDay.current(referenceDate))
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                if result.isActive {
                    Text(verbatim: text.whatIfHeadline(result)).font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                NativeWhatIfBar(
                    title: Text.shell("Current plan"), money: result.current,
                    fraction: result.current.isPositive ? 1 : 0, outlined: false
                )
                .accessibilityIdentifier("native.chart.whatIf.current")
                NativeWhatIfBar(
                    title: Text.shell("What if"), money: result.remaining, fraction: fraction, outlined: true
                )
                .accessibilityIdentifier("native.chart.whatIf.remaining")
            }
            .padding(.vertical, 4)
            .animation(reduceMotion ? nil : Motion.settle(), value: result)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: text.whatIfLabel(result)))
            .accessibilityValue(Text(verbatim: text.whatIfHeadline(result, spoken: true)))
            .accessibilityIdentifier("native.chart.whatIf")
        }

        private var fraction: Double {
            result.remainingShare.flatMap { OverviewChartGeometry.value(ExactQuantity(value: $0, unit: .scalar)) } ?? 0
        }
    }

    private struct NativeWhatIfBar: View {
        let title: Text
        let money: Money
        let fraction: Double
        let outlined: Bool
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures

        private static let height: CGFloat = 12
        private static let outline: CGFloat = 2

        private var colors: OverviewColors { .init(palette: palette) }

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    title.font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                    Spacer(minLength: 8)
                    OverviewAmount(
                        money: money,
                        time: figures.text(money, on: NativeFinancialDay.current(referenceDate), as: .cost))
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
        @Binding var excluded: Set<EntityID<Subscription>>
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Figures private var figures

        private var text: NativeSubscriptionCostText {
            .init(locale: locale, figures: figures, today: NativeFinancialDay.current(referenceDate))
        }

        var body: some View {
            ForEach(rows) { row in
                Toggle(isOn: binding(for: row.subscriptionID)) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: row.name)
                        Text(verbatim: text.amount(row.total)).font(.caption).monospacedDigit()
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
