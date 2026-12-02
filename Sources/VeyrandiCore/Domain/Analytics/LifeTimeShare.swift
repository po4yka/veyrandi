public enum LifeTimeShareGap: Error, Hashable, Sendable {
    case estimate(LongevityGap)
    case earningBasis(LifeTimeGap)
}

public struct LifeTimeShare: Hashable, Sendable {
    public static let hoursPerYear: Int64 = 8766

    public let hours: ExactRational
    public let percent: ClosedRange<ExactDecimal>?

    public init(hours: ExactRational, estimate: LongevityEstimate) throws {
        self.hours = hours
        let low = try Self.percent(of: hours, years: estimate.highYears)
        let high = try Self.percent(of: hours, years: estimate.lowYears)
        let floor = try ExactRational(ExactDecimal("0.01"))
        guard try !high.subtracting(floor).isNegative else {
            percent = nil
            return
        }
        let tenth = try ExactRational(ExactDecimal("0.1"))
        let scale = try DecimalQuantization(scale: try low.subtracting(tenth).isNegative ? 2 : 1)
        percent = try low.quantized(using: scale).value...high.quantized(using: scale).value
    }

    public static func share(
        of equivalent: Result<LifeTimeEquivalent, LifeTimeGap>, estimate: Result<LongevityEstimate, LongevityGap>
    ) throws -> Result<LifeTimeShare, LifeTimeShareGap> {
        switch (equivalent, estimate) {
        case (.failure(let gap), _): .failure(.earningBasis(gap))
        case (_, .failure(let gap)): .failure(.estimate(gap))
        case (.success(let time), .success(let years)): .success(try LifeTimeShare(hours: time.hours, estimate: years))
        }
    }

    private static func percent(of hours: ExactRational, years: Int) throws -> ExactRational {
        let life = ExactRational(ExactDecimal(integer: Int64(years) * hoursPerYear))
        return try hours.multiplied(by: ExactRational(ExactDecimal(integer: 100))).divided(by: life)
    }
}
