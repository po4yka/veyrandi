public import VeyrandiCore

public struct NativeIncomeProfile: Hashable, Sendable {
    public let monthlyHouseholdIncome: Money
    public let adults: Int
    public let children: Int

    public init(monthlyHouseholdIncome: Money, adults: Int, children: Int) throws {
        guard !monthlyHouseholdIncome.isNegative, (1...20).contains(adults), (0...20).contains(children) else {
            throw DomainValidationError.invalidValue("income profile")
        }
        self.monthlyHouseholdIncome = monthlyHouseholdIncome; self.adults = adults; self.children = children
    }
}

public enum NativeIncomeFact: Hashable, Sendable {
    case lowerIncomeShare(lower: Int, upper: Int)
    case timesAverage(ExactDecimal)
}

public enum NativeIncomePosition {
    public static func equivalenceScale(_ profile: NativeIncomeProfile) throws -> ExactRational {
        let others = try ExactRational(ExactDecimal("0.5")).multiplied(
            by: ExactRational(ExactDecimal(integer: Int64(profile.adults - 1))))
        let children = try ExactRational(ExactDecimal("0.3")).multiplied(
            by: ExactRational(ExactDecimal(integer: Int64(profile.children))))
        return try ExactRational.one.adding(others).adding(children)
    }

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

    private static func percent(_ share: ExactRational) throws -> Int {
        let value = try share.multiplied(by: ExactRational(ExactDecimal(integer: 100)))
        guard let percent = Int(try value.quantized(using: DecimalQuantization(scale: 0)).value.canonicalString) else {
            throw DomainValidationError.invalidValue("percent")
        }
        return percent
    }
}
