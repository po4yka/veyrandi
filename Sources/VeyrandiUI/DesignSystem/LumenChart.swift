#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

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
