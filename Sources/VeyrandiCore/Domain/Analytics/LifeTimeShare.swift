import Foundation

public enum LifeTimeShareGap: Error, Hashable, Sendable {
    case estimate(LongevityGap)
    case earningBasis(LifeTimeGap)
}

public struct LifeTimeShare: Hashable, Sendable {
    public let hours: ExactRational
    public let percent: ClosedRange<ExactDecimal>?

    public init(
        hours: ExactRational, estimate: LongevityEstimate, denominator: LifeTimeDenominator = .allHours
    ) throws {
        try self.init(
            hours: hours,
            longest: denominator.hours(from: estimate.age, years: ExactDecimal(integer: Int64(estimate.highYears))),
            shortest: denominator.hours(from: estimate.age, years: ExactDecimal(integer: Int64(estimate.lowYears))))
    }

    public init(hours: ExactRational, healthy: HealthyYears) throws {
        let years = try ExactDecimal(String(format: "%.1f", healthy.years))
        let life = try LifeTimeDenominator.allHours.hours(from: healthy.age, years: years)
        try self.init(hours: hours, longest: life, shortest: life)
    }

    private init(hours: ExactRational, longest: ExactRational, shortest: ExactRational) throws {
        self.hours = hours
        guard longest.isPositive, shortest.isPositive else { percent = nil; return }
        let hundred = ExactRational(ExactDecimal(integer: 100))
        let low = try hours.multiplied(by: hundred).divided(by: longest)
        let high = try hours.multiplied(by: hundred).divided(by: shortest)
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
}
