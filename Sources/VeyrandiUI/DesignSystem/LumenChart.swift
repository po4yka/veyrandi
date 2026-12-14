#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    extension Lumen {
        static func daySlot(_ color: Color, lit: Bool, flat: Bool) -> LinearGradient {
            let top = lit ? (flat ? 0.26 : 0.05) : (flat ? 0.14 : 0.08)
            let foot = lit ? (flat ? 0.26 : 0.42) : (flat ? 0.14 : 0.08)
            return LinearGradient(
                colors: [color.opacity(top), color.opacity(foot)], startPoint: .top, endPoint: .bottom)
        }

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
