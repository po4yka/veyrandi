// swiftlint:disable:next unused_import
import Darwin

enum NativeChartGeometry {
    static func axisStep(span: Double, targetIntervals: Double = 3.2, minimum: Double = 1) -> Double {
        guard span.isFinite, span > 0, targetIntervals > 0 else { return max(minimum, 1) }
        let raw = max(span / targetIntervals, minimum)
        let magnitude = pow(10, (log10(raw)).rounded(.down))
        for factor in [1.0, 2.0, 2.5, 5.0] where factor * magnitude >= raw {
            return factor * magnitude
        }
        return 10 * magnitude
    }

    static func axis(
        values: [Double], includeZero: Bool = false, minimumStep: Double = 1
    ) -> (domain: ClosedRange<Double>, ticks: [Double]) {
        var finite = values.filter(\.isFinite)
        if includeZero { finite.append(0) }
        guard let low = finite.min(), let high = finite.max() else { return (0...1, [0, 1]) }
        let step = axisStep(span: max(high - low, 1), minimum: minimumStep)
        guard high > low else {
            let middle = (low / step).rounded() * step
            return ((middle - step)...(middle + step), [middle - step, middle, middle + step])
        }
        let floor = (low / step).rounded(.down) * step
        var ceiling = (high / step).rounded(.up) * step
        if ceiling <= floor { ceiling = floor + step }
        var ticks: [Double] = []
        var tick = floor
        while tick <= ceiling + step / 1000 {
            ticks.append(tick)
            tick += step
        }
        return (floor...ceiling, ticks)
    }

    static func runs<Point>(_ points: [Point], hasValue: (Point) -> Bool) -> [[Point]] {
        var result: [[Point]] = []
        var current: [Point] = []
        for point in points {
            if hasValue(point) {
                current.append(point)
            } else if !current.isEmpty {
                result.append(current)
                current = []
            }
        }
        if !current.isEmpty { result.append(current) }
        return result
    }

    static func nearest<Point>(to target: Double, in points: [Point], position: (Point) -> Double?) -> Point? {
        var best: (point: Point, distance: Double)?
        for point in points {
            guard let place = position(point), place.isFinite else { continue }
            let distance = abs(place - target)
            if let current = best, current.distance <= distance { continue }
            best = (point, distance)
        }
        return best?.point
    }
}
