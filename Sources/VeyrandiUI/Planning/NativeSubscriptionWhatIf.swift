#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The result of the what-if: the saving headline, once a switch is off, and two bars (DESIGN.md section 5, owner
    /// decision of 2026-10-11); the caption of the switches carries the prompt while every switch is on. The
    /// current plan is a filled ink bar at full width; the what-if bar is outlined, because it is not a plan, and its
    /// width is its share of the current plan. The bars reshape on the settle curve; Reduce Motion shows the new
    /// widths at once. The result reads as one element; the toggles are the list equivalent.
    struct NativeSubscriptionWhatIfResult: View {
        let result: NativeSubscriptionWhatIf
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private var text: NativeSubscriptionCostText { .init(locale: locale) }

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
            .accessibilityValue(Text(verbatim: text.whatIfHeadline(result)))
            .accessibilityIdentifier("native.chart.whatIf")
        }

        /// The width of the what-if bar over the width of the current plan. A plan that costs nothing, or a plan with
        /// everything left out, is a valid zero: its bar is the track only.
        private var fraction: Double {
            result.remainingShare.flatMap { OverviewChartGeometry.value(ExactQuantity(value: $0, unit: .scalar)) } ?? 0
        }
    }

    /// One bar of the what-if: the title and the amount over a track. The filled bar is the chart ink; the outlined
    /// bar draws the ink as an outline. A bar shorter than its round cap stays hidden, and a valid zero is the track
    /// only.
    private struct NativeWhatIfBar: View {
        let title: Text
        let money: Money
        let fraction: Double
        let outlined: Bool
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme

        private static let height: CGFloat = 12
        private static let outline: CGFloat = 2

        private var colors: OverviewColors { .init(palette: palette) }

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    title.font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                    Spacer(minLength: 8)
                    OverviewAmount(money: money)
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

    /// A switch for each subscription of the plan, largest first. A switch that is on keeps the subscription in the
    /// plan; a switch that is off leaves it out of the what-if. Every switch is on at first. `excluded` holds the
    /// subscriptions that are off. Nothing is paused or cancelled and nothing is written.
    struct NativeSubscriptionWhatIfToggles: View {
        let rows: [NativeSubscriptionPlanRow]
        @Binding var excluded: Set<EntityID<Subscription>>
        @Environment(\.locale) private var locale

        private var text: NativeSubscriptionCostText { .init(locale: locale) }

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
