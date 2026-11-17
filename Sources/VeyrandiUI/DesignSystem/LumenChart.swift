#if os(iOS)
    import SwiftUI

    /// The chart light of the Lumen foundation (docs/design/overview-visual-foundation.md): the slot of a day in
    /// the daily columns, the band of the Flow chart, and the callout of a scrub.
    extension Lumen {
        /// The slot behind one day column, as tall as the plot. Today has a quiet flat slot. The selected day
        /// (`lit`) has a light that rises from the baseline and fades to the top of the plot. `flat` is the
        /// Reduce Transparency and Increase Contrast form: one plain, stronger fill.
        static func daySlot(_ color: Color, lit: Bool, flat: Bool) -> LinearGradient {
            let top = lit ? (flat ? 0.26 : 0.05) : (flat ? 0.14 : 0.08)
            let foot = lit ? (flat ? 0.26 : 0.42) : (flat ? 0.14 : 0.08)
            return LinearGradient(
                colors: [color.opacity(top), color.opacity(foot)], startPoint: .top, endPoint: .bottom)
        }

        /// A Flow band: the income color where the money leaves the Income node, the color of the target where it
        /// arrives, and a softer middle, so the labels lead and the nodes hold the weight. `start` and `end` are
        /// the horizontal positions of the two nodes in the unit space of the view that draws the band.
        static func flowBand(
            from source: Color, to target: Color, strength: Double, start: CGFloat, end: CGFloat
        ) -> LinearGradient {
            LinearGradient(
                stops: [
                    .init(color: source.opacity(strength), location: 0),
                    .init(color: target.opacity(strength * 0.62), location: 0.55),
                    .init(color: target.opacity(strength), location: 1),
                ], startPoint: .init(x: start, y: 0.5), endPoint: .init(x: end, y: 0.5))
        }
    }

    /// A small capsule label on a chart: the amount at the end of a scrub leader, or the name of a rule. It is an
    /// opaque card surface with a hairline in the color of its mark.
    struct LumenChartCallout<Label: View>: View {
        let color: Color
        @ViewBuilder let label: Label

        var body: some View {
            label
                .font(.caption2.weight(.semibold)).monospacedDigit().lineLimit(1)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(Lumen.card, in: Capsule())
                .overlay { Capsule().strokeBorder(color, lineWidth: 1) }
        }
    }
#endif
