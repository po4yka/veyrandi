#if os(iOS)
    import SwiftUI
    import UIKit
    import VeyrandiPresentation

    struct NativeShareTrack: View {
        let fraction: Double?
        var color: Color?
        var height: CGFloat = 4
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme

        var body: some View {
            let colors = OverviewColors(palette: palette)
            let track = colors.ink.opacity(NativeChartStyle.trackOpacity(scheme))
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    if fraction == nil, !hidden {
                        Capsule().stroke(track, style: .init(lineWidth: 1, dash: [3, 3]))
                    } else {
                        Capsule().fill(track)
                    }
                    if !hidden, let fraction, fraction.isFinite, fraction > 0 {
                        let width = geometry.size.width * min(1, fraction)
                        if width >= height {
                            Capsule().fill(color ?? Lumen.tint(palette)).frame(width: width)
                        }
                    }
                }
            }
            .frame(height: height)
            .accessibilityHidden(true)
        }
    }

    struct NativePlannedStripes: View {
        let color: Color
        var spacing: CGFloat = 7
        var lineWidth: CGFloat = 1.5

        var body: some View {
            Canvas { context, size in
                var path = Path()
                var offset = -size.height
                while offset < size.width {
                    path.move(to: CGPoint(x: offset, y: 0))
                    path.addLine(to: CGPoint(x: offset + size.height, y: size.height))
                    offset += spacing
                }
                context.stroke(path, with: .color(color), lineWidth: lineWidth)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }

        @MainActor
        static func paint(color: Color, colorScheme: ColorScheme, displayScale: CGFloat) -> ImagePaint? {
            let key = StripeKey(color: color, colorScheme: colorScheme, displayScale: displayScale)
            if let cached = stripeCache[key] { return cached }
            let tile = NativePlannedStripes(color: color).frame(width: 8, height: 8)
                .environment(\.colorScheme, colorScheme)
            let renderer = ImageRenderer(content: tile)
            renderer.scale = displayScale
            let paint = renderer.uiImage.map { ImagePaint(image: Image(uiImage: $0), scale: 1 / displayScale) }
            if let paint {
                if stripeCache.count >= Self.cacheLimit { stripeCache.removeAll() }
                stripeCache[key] = paint
            }
            return paint
        }

        private struct StripeKey: Hashable {
            let color: Color
            let colorScheme: ColorScheme
            let displayScale: CGFloat
        }

        private static let cacheLimit = 16
        @MainActor private static var stripeCache: [StripeKey: ImagePaint] = [:]
    }
#endif
