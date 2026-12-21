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
    }

    struct LumenChartCallout<Label: View>: View {
        let color: Color
        @ViewBuilder let label: Label

        var body: some View {
            label
                .font(Font.allo(.caption2, weight: .medium)).monospacedDigit().lineLimit(1)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(Lumen.card, in: Capsule())
                .overlay { Capsule().strokeBorder(color, lineWidth: 1) }
        }
    }
#endif
