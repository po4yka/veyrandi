extension NativeBudgetBarShares {
    public struct Segments: Hashable, Sendable {
        public let limit: Double?
        public let overflow: Double?
    }

    public func segments(width: Double, cap: Double, gap: Double) -> Segments {
        guard width.isFinite, width > 0 else { return Segments(limit: nil, overflow: nil) }
        switch status {
        case .incomplete, .unavailable:
            return Segments(limit: nil, overflow: nil)
        case .within:
            return Segments(limit: Self.shown(width * fill, cap: cap), overflow: nil)
        case .over:
            let overflow = width * (1 - limitShare) - gap / 2
            guard overflow >= cap else { return Segments(limit: Self.shown(width, cap: cap), overflow: nil) }
            return Segments(limit: Self.shown(width * limitShare - gap / 2, cap: cap), overflow: overflow)
        }
    }

    private static func shown(_ width: Double, cap: Double) -> Double? {
        width.isFinite && width >= cap ? width : nil
    }
}
