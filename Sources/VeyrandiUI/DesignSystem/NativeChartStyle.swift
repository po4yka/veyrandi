#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeChartValueMarker: View {
        static let diameter: CGFloat = 24
        static let dotDiameter: CGFloat = 7
        nonisolated static let guideDash = NativeChartStyle.guideDash

        var body: some View {
            Circle().fill(.tint)
                .frame(width: Self.dotDiameter, height: Self.dotDiameter)
                .frame(width: Self.diameter, height: Self.diameter)
                .lumenFloating(in: .circle)
                .accessibilityHidden(true)
        }
    }
#endif
