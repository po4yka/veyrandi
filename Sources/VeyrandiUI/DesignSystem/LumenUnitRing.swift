#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenUnitRingBand: View {
        let progress: Double
        let center: CGPoint
        let reach: Double

        static func reach(from origin: CGPoint, in frame: CGRect) -> Double {
            hypot(max(origin.x - frame.minX, frame.maxX - origin.x), max(origin.y - frame.minY, frame.maxY - origin.y))
                + 60
        }

        var body: some View {
            let light = LumenMood.life.stops[0].opacity(0.5 * sin(.pi * min(max(progress, 0), 1)))
            Rectangle().fill(.white)
                .colorEffect(
                    NativeShaderLibrary.library.veyrandiRingLight(
                        .float2(center), .float(progress * reach), .float(26), .color(light)))
        }
    }
#endif
