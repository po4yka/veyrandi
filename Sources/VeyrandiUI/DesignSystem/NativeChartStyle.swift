#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    enum NativeChartStyle {
        static func trackOpacity(_ scheme: ColorScheme) -> Double {
            scheme == .dark ? 0.14 : 0.08
        }

        static let segmentGap: CGFloat = 2
        static let earlierLineWidth: CGFloat = 2
        static let currentLineWidth: CGFloat = 2.5
        static let endDotDiameter: CGFloat = 8
        static let markDiameter: CGFloat = 5
        static let selectedDotDiameter: CGFloat = 13
        static let ruleWidth: CGFloat = 1
        static let dash = LumenThreadPaint.dash
        static let plannedBaseOpacity = 0.08
        static let plannedStripeOpacity = 0.32
        static let outlineOpacity = 0.8
        static let guideOpacity = 0.55
        static let dimOpacity = 0.35
    }

    struct NativeChartValueMarker: View {
        static let diameter: CGFloat = 24
        static let dotDiameter: CGFloat = 7
        nonisolated static let guideDash: [CGFloat] = [1, 3]

        var body: some View {
            Circle().fill(.tint)
                .frame(width: Self.dotDiameter, height: Self.dotDiameter)
                .frame(width: Self.diameter, height: Self.diameter)
                .lumenFloating(in: .circle)
                .accessibilityHidden(true)
        }
    }
#endif
