import CoreGraphics

struct NativeRadialCurveSegment: Hashable {
    let control1: CGPoint
    let control2: CGPoint
    let end: CGPoint
}

enum NativeRadialPlanGeometry {
    static func ringStep(largest: Double) -> Double {
        NativeChartGeometry.axisStep(span: largest, targetIntervals: 3)
    }

    static func ringTop(largest: Double) -> Double { 3 * ringStep(largest: largest) }

    static func direction(index: Int, count: Int) -> CGPoint {
        guard count > 0 else { return CGPoint(x: 0, y: -1) }
        let angle = Double(index) / Double(count) * 2 * .pi - .pi / 2
        return CGPoint(x: cos(angle), y: sin(angle))
    }

    static func point(index: Int, count: Int, fraction: Double, center: CGPoint, radius: Double) -> CGPoint {
        let unit = direction(index: index, count: count)
        let distance = CGFloat(radius * fraction)
        return CGPoint(x: center.x + unit.x * distance, y: center.y + unit.y * distance)
    }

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
