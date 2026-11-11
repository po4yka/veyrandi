public import Foundation
public import VeyrandiCore

/// The private inputs of the income comparison. They stay on this device, in Settings › Privacy.
public struct NativeIncomeProfile: Hashable, Sendable {
    /// The net income of the whole household in a month, after tax. Only a source in the same currency compares it.
    public let monthlyHouseholdIncome: Money
    /// People of 14 and over, the person included.
    public let adults: Int
    /// Children under 14.
    public let children: Int

    public init(monthlyHouseholdIncome: Money, adults: Int, children: Int) throws {
        guard !monthlyHouseholdIncome.isNegative, (1...20).contains(adults), (0...20).contains(children) else {
            throw DomainValidationError.invalidValue("income profile")
        }
        self.monthlyHouseholdIncome = monthlyHouseholdIncome; self.adults = adults; self.children = children
    }
}

/// One fact of the comparison. It is never a score or advice.
public enum NativeIncomeFact: Hashable, Sendable {
    /// The share of people in the area whose income is lower, as whole percents from `lower` to `upper`. Equal
    /// bounds are one point.
    case lowerIncomeShare(lower: Int, upper: Int)
    /// The income per person of the household over the average of the area, rounded half to even to one place.
    case timesAverage(ExactDecimal)
}

public enum NativeIncomePosition {
    /// The household size on the modified OECD scale that Eurostat uses: 1 for the first adult, 0.5 for each other
    /// person of 14 and over, and 0.3 for each child under 14.
    public static func equivalenceScale(_ profile: NativeIncomeProfile) throws -> ExactRational {
        let others = try ExactRational(ExactDecimal("0.5")).multiplied(
            by: ExactRational(ExactDecimal(integer: Int64(profile.adults - 1))))
        let children = try ExactRational(ExactDecimal("0.3")).multiplied(
            by: ExactRational(ExactDecimal(integer: Int64(profile.children))))
        return try ExactRational.one.adding(others).adding(children)
    }

    /// The fact of the profile against the table. Eurostat deciles give the band of people with a lower equivalised
    /// annual income; below the first cut-off is 0 to 10 percent, and above the last is 90 to 100. A value on a
    /// cut-off is that point. The Geostat average gives a ratio only; no rank comes from an average.
    public static func fact(_ profile: NativeIncomeProfile, table: NativeStatisticalTable) throws -> NativeIncomeFact {
        guard profile.monthlyHouseholdIncome.currency == table.source.currency else {
            throw DomainValidationError.currencyMismatch
        }
        let monthly = ExactRational(profile.monthlyHouseholdIncome.amount)
        switch table.values {
        case .deciles(let cuts):
            let annual = try monthly.multiplied(by: ExactRational(ExactDecimal(integer: 12)))
            let equivalised = try annual.divided(by: equivalenceScale(profile))
            let thresholds = try cuts.enumerated().map { index, cut in
                let share = try ExactRational(
                    numerator: ExactDecimal(integer: Int64(index + 1)), denominator: ExactDecimal(integer: 10))
                return try DistributionThreshold(
                    value: ExactRational(cut), below: RationalInterval(lower: share, upper: share))
            }
            let distribution = try ThresholdDistribution(
                thresholds: thresholds, tailPolicy: .sourcePermitsOneSidedBounds)
            guard let position = try distribution.position(of: equivalised) else {
                throw DomainValidationError.invalidValue("decile position")
            }
            return .lowerIncomeShare(
                lower: try percent(position.below.lower), upper: try percent(position.below.upper))
        case .monthlyAverage(let average):
            let people = ExactRational(ExactDecimal(integer: Int64(profile.adults + profile.children)))
            let ratio = try monthly.divided(by: people).divided(by: ExactRational(average))
            return .timesAverage(try ratio.quantized(using: DecimalQuantization(scale: 1)).value)
        }
    }

    /// A share that the deciles hold, 0 to 1 in tenths, as whole percents.
    private static func percent(_ share: ExactRational) throws -> Int {
        let value = try share.multiplied(by: ExactRational(ExactDecimal(integer: 100)))
        guard let percent = Int(try value.quantized(using: DecimalQuantization(scale: 0)).value.canonicalString) else {
            throw DomainValidationError.invalidValue("percent")
        }
        return percent
    }
}
