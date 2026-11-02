#if os(iOS)
    import SwiftUI
    import UIKit

    /// Shared chart conventions of DESIGN.md sections 4, 5, 9 and 10. Colors come from `OverviewColors`, motion
    /// tokens from `Motion`, and amounts from `OverviewAmount` and `OverviewPresentation`.
    enum NativeChartStyle {
        /// The neutral track is the chart ink at low alpha: 8 percent in light and 14 percent in dark
        /// (DESIGN.md section 9, the alpha table; `trackAlpha` in the token source).
        static func trackOpacity(_ scheme: ColorScheme) -> Double {
            scheme == .dark ? 0.14 : 0.08
        }

        /// The surface gap between the parts of one strip, ring, or split column.
        static let segmentGap: CGFloat = 2
        static let earlierLineWidth: CGFloat = 2
        /// DESIGN.md section 9, D9: the current period of a trend line is heavier and ends with a dot.
        static let currentLineWidth: CGFloat = 2.5
        static let endDotDiameter: CGFloat = 8
        static let markDiameter: CGFloat = 5
        /// The enlarged mark of a selected point.
        static let selectedDotDiameter: CGFloat = 13
        static let ruleWidth: CGFloat = 1
        static let dash: [CGFloat] = [4, 4]
        /// The faint ink base under the planned stripes of an area (the radial plan).
        static let plannedBaseOpacity = 0.08
        /// The planned stripes in the ink: the radial plan and the charge stream draw them at this alpha.
        static let plannedStripeOpacity = 0.32
        /// The ink outline of a planned area.
        static let outlineOpacity = 0.8
        /// The thin guide of a selected spoke or period.
        static let guideOpacity = 0.55
        /// The other marks while one is selected (DESIGN.md section 5, the Over time exception dims the rest).
        static let dimOpacity = 0.35
    }

    /// A share of a whole as an ink fill on a neutral track (DESIGN.md section 5, track and strip language).
    /// Hidden amounts draw the empty track. A missing value (`nil`) draws a dashed empty track, as a missing
    /// column does; a valid zero draws the plain track. A fill shorter than its round cap stays hidden.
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
                            Capsule().fill(color ?? colors.ink).frame(width: width)
                        }
                    }
                }
            }
            .frame(height: height)
            .accessibilityHidden(true)
        }
    }

    /// One striped pattern at 135 degrees in the series color for planned and estimated parts (DESIGN.md
    /// section 5): the stripes run from the top left to the bottom right, as the mockup pattern does, with a
    /// perpendicular period of about 5 pt (a horizontal step of 7 pt). Place it in an overlay and clip it with
    /// the shape of the part; it takes no touches.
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

        /// A tiled paint of the stripes for a Swift Charts mark. It is rendered in the appearance of the chart,
        /// because an asset color resolves per appearance, and cached for each color, scheme, and display scale, so a
        /// chart body that asks for it again does not render the tile again. A few entries exist at most: the
        /// palettes times the two schemes.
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
