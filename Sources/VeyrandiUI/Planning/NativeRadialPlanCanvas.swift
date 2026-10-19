#if os(iOS)
    import CoreGraphics
    import SwiftUI

    /// The radii of the plan as fractions of the plot radius. A `Shape` that animates it gets every intermediate
    /// set of radii while the settle curve runs, so the area reshapes from the old to the new values.
    struct NativeRadialFractions: VectorArithmetic, Equatable {
        var values: [Double]

        static let zero = NativeRadialFractions(values: [])

        static func + (lhs: Self, rhs: Self) -> Self { combine(lhs, rhs) { $0 + $1 } }
        static func - (lhs: Self, rhs: Self) -> Self { combine(lhs, rhs) { $0 - $1 } }
        static func += (lhs: inout Self, rhs: Self) { lhs = lhs + rhs }
        static func -= (lhs: inout Self, rhs: Self) { lhs = lhs - rhs }

        mutating func scale(by rhs: Double) { values = values.map { $0 * rhs } }

        var magnitudeSquared: Double { values.reduce(0) { $0 + $1 * $1 } }

        private static func combine(_ lhs: Self, _ rhs: Self, _ operation: (Double, Double) -> Double) -> Self {
            let count = max(lhs.values.count, rhs.values.count)
            return .init(
                values: (0..<count).map { index in
                    operation(
                        lhs.values.indices.contains(index) ? lhs.values[index] : 0,
                        rhs.values.indices.contains(index) ? rhs.values[index] : 0)
                })
        }
    }

    /// The closed area through the values of the plan: a smooth curve through the months, because the year wraps,
    /// and straight edges between the subscriptions, because they are separate items. The area is the shape of the
    /// base fill, the clip of the planned stripes, and the outline.
    struct NativeRadialAreaShape: Shape {
        var fractions: NativeRadialFractions
        let radius: CGFloat
        let smooth: Bool

        var animatableData: NativeRadialFractions {
            get { fractions }
            set { fractions = newValue }
        }

        func path(in rect: CGRect) -> Path {
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let count = fractions.values.count
            let points = fractions.values.indices.map { index in
                NativeRadialPlanGeometry.point(
                    index: index, count: count, fraction: fractions.values[index], center: center,
                    radius: Double(radius))
            }
            var path = Path()
            guard let first = points.first else { return path }
            path.move(to: first)
            if smooth {
                for segment in NativeRadialPlanGeometry.closedCurve(points) {
                    path.addCurve(to: segment.end, control1: segment.control1, control2: segment.control2)
                }
            } else {
                for point in points.dropFirst() { path.addLine(to: point) }
            }
            path.closeSubpath()
            return path
        }
    }

    /// The points of the plan on their spokes. `onlySelected` draws the larger point of the selected spoke; the
    /// other shape draws every other point.
    struct NativeRadialDotsShape: Shape {
        static let regularRadius = NativeChartStyle.markDiameter / 2
        static let selectedRadius = NativeChartStyle.selectedDotDiameter / 2

        var fractions: NativeRadialFractions
        let radius: CGFloat
        let selected: Int?
        let onlySelected: Bool

        var animatableData: NativeRadialFractions {
            get { fractions }
            set { fractions = newValue }
        }

        func path(in rect: CGRect) -> Path {
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let count = fractions.values.count
            var path = Path()
            for index in fractions.values.indices where (index == selected) == onlySelected {
                let point = NativeRadialPlanGeometry.point(
                    index: index, count: count, fraction: fractions.values[index], center: center,
                    radius: Double(radius))
                let size = onlySelected ? Self.selectedRadius : Self.regularRadius
                path.addEllipse(in: CGRect(x: point.x - size, y: point.y - size, width: 2 * size, height: 2 * size))
            }
            return path
        }
    }

    /// The square plot of the radial plan (DESIGN.md section 5, subscription plan): three hairline rings, one
    /// spoke per item, the area with a faint ink base, the planned stripes clipped to it, an ink outline, and ink
    /// points. The selected spoke gets a thin ink guide and a larger point; the other points dim. The rings and
    /// spokes are a `Canvas`; the area and the points are shapes, so a change of the radii reshapes them on the
    /// caller's animation.
    struct NativeRadialPlanCanvas: View {
        let fractions: NativeRadialFractions
        let radius: CGFloat
        let smooth: Bool
        let selected: Int?
        let side: CGFloat
        @Environment(\.nativePalette) private var palette

        /// The hairline of the rings and the spokes.
        private static let hairline: CGFloat = 0.75
        /// The surface ring around a point, thicker around the selected one.
        private static let haloWidth: CGFloat = 1.5
        private static let selectedHaloWidth: CGFloat = 2.5

        private var colors: OverviewColors { .init(palette: palette) }

        var body: some View {
            let area = NativeRadialAreaShape(fractions: fractions, radius: radius, smooth: smooth)
            ZStack {
                grid
                area.fill(colors.ink.opacity(NativeChartStyle.plannedBaseOpacity))
                NativePlannedStripes(color: colors.ink.opacity(NativeChartStyle.plannedStripeOpacity)).clipShape(area)
                area.stroke(
                    colors.ink.opacity(NativeChartStyle.outlineOpacity),
                    style: StrokeStyle(lineWidth: NativeChartStyle.earlierLineWidth, lineJoin: .round))
                dots(onlySelected: false).opacity(selected == nil ? 1 : NativeChartStyle.dimOpacity)
                dots(onlySelected: true)
            }
            .frame(width: side, height: side)
        }

        /// Three hairline rings at round amounts and one hairline spoke per item; the selected spoke is a thin ink
        /// guide.
        private var grid: some View {
            let count = fractions.values.count
            let ring = colors.neutral
            let guide = colors.ink.opacity(NativeChartStyle.guideOpacity)
            let plotRadius = radius
            let chosen = selected
            return Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                for step in 1...3 {
                    let ringRadius = plotRadius * CGFloat(step) / 3
                    let frame = CGRect(
                        x: center.x - ringRadius, y: center.y - ringRadius, width: 2 * ringRadius,
                        height: 2 * ringRadius)
                    context.stroke(Path(ellipseIn: frame), with: .color(ring), lineWidth: Self.hairline)
                }
                for index in 0..<count {
                    var spoke = Path()
                    spoke.move(to: center)
                    spoke.addLine(
                        to: NativeRadialPlanGeometry.point(
                            index: index, count: count, fraction: 1, center: center, radius: Double(plotRadius)))
                    let isChosen = index == chosen
                    let width = isChosen ? NativeChartStyle.ruleWidth : Self.hairline
                    context.stroke(spoke, with: .color(isChosen ? guide : ring), lineWidth: width)
                }
            }
        }

        private func dots(onlySelected: Bool) -> some View {
            let dots = NativeRadialDotsShape(
                fractions: fractions, radius: radius, selected: selected, onlySelected: onlySelected)
            return ZStack {
                dots.fill(colors.ink)
                dots.stroke(.background, lineWidth: onlySelected ? Self.selectedHaloWidth : Self.haloWidth)
            }
        }
    }
#endif
