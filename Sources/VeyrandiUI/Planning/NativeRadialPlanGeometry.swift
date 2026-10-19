import CoreGraphics

/// A cubic segment of the closed curve through the values of the months.
struct NativeRadialCurveSegment: Hashable {
    let control1: CGPoint
    let control2: CGPoint
    let end: CGPoint
}

/// The geometry of the radial plan (DESIGN.md section 5, subscription plan; root mockup `scRadar`): one spoke per
/// item, clockwise from 12 o'clock, three hairline rings at round amounts, and a closed area through the values.
/// These are renderer numbers: a `Double` here never becomes a shown or spoken amount.
enum NativeRadialPlanGeometry {
    /// The step between the three rings: the outer ring is at or above the largest value, and the step is a whole
    /// currency unit at least (`NativeChartGeometry.axisStep`).
    static func ringStep(largest: Double) -> Double {
        NativeChartGeometry.axisStep(span: largest, targetIntervals: 3)
    }

    /// The value at the outer ring.
    static func ringTop(largest: Double) -> Double { 3 * ringStep(largest: largest) }

    /// The unit direction of spoke `index` of `count`: the first spoke points up and the rest follow clockwise.
    /// The y axis points down, as in the view coordinates.
    static func direction(index: Int, count: Int) -> CGPoint {
        guard count > 0 else { return CGPoint(x: 0, y: -1) }
        let angle = Double(index) / Double(count) * 2 * .pi - .pi / 2
        return CGPoint(x: cos(angle), y: sin(angle))
    }

    /// The point of a value on its spoke: `fraction` of `radius` from the center.
    static func point(index: Int, count: Int, fraction: Double, center: CGPoint, radius: Double) -> CGPoint {
        let unit = direction(index: index, count: count)
        let distance = CGFloat(radius * fraction)
        return CGPoint(x: center.x + unit.x * distance, y: center.y + unit.y * distance)
    }

    /// The segments of a smooth closed Catmull-Rom curve through `points`, starting at the first point. The dots
    /// carry the exact values, so the curve only needs to look smooth.
    static func closedCurve(_ points: [CGPoint]) -> [NativeRadialCurveSegment] {
        let count = points.count
        guard count >= 3 else { return points.map { .init(control1: $0, control2: $0, end: $0) } }
        return points.indices.map { index in
            let previous = points[(index - 1 + count) % count]
            let start = points[index]
            let end = points[(index + 1) % count]
            let after = points[(index + 2) % count]
            return .init(
                control1: CGPoint(x: start.x + (end.x - previous.x) / 6, y: start.y + (end.y - previous.y) / 6),
                control2: CGPoint(x: end.x - (after.x - start.x) / 6, y: end.y - (after.y - start.y) / 6),
                end: end)
        }
    }
}
