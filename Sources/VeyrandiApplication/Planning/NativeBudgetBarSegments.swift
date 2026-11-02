extension NativeBudgetBarShares {
    /// The widths of the parts of a bar, in the unit of the track width, for a track of `width`.
    public struct Segments: Hashable, Sendable {
        /// The part from the leading end: the fill within a limit, or the part up to the limit of an over budget.
        /// `nil` when it is shorter than the round cap, so it stays hidden.
        public let limit: Double?
        /// The overflow of an over budget, at the trailing end after the gap. `nil` when it is shorter than the round
        /// cap, so it stays hidden.
        public let overflow: Double?
    }

    /// The parts of the bar in a track of `width` (DESIGN.md section 5, track and strip language). A part shorter
    /// than `cap`, the height of its round ends, stays hidden. An over budget draws the part up to the limit, a `gap`
    /// of surface, and the overflow; each part gives half of the gap. An overflow that stays hidden leaves the whole
    /// track to the limit part. An incomplete or unavailable budget has no part.
    public func segments(width: Double, cap: Double, gap: Double) -> Segments {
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
