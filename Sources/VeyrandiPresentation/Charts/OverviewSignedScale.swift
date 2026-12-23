public struct OverviewSignedScale: Hashable, Sendable {
    private let low: Double
    private let high: Double

    public init(_ values: [Double]) {
        low = min(0, values.min() ?? 0)
        high = max(0, values.max() ?? 0)
    }

    public func zero(width: Double, minimum: Double) -> Double {
        guard high > low else { return 0 }
        let place = width * -low / (high - low)
        guard low < 0, high > 0, width >= minimum * 2 else { return place }
        return min(max(place, minimum), width - minimum)
    }

    public func bar(_ value: Double, width: Double, minimum: Double) -> (start: Double, length: Double) {
        let zero = zero(width: width, minimum: minimum)
        guard value != 0, high > low else { return (zero, 0) }
        let side = value < 0 ? zero : width - zero
        let length = min(side, max(minimum, side * abs(value) / (value < 0 ? -low : high)))
        return (value < 0 ? zero - length : zero, length)
    }
}
