public import VeyrandiCore

public enum OverviewChartGeometry {
    public struct Flow {
        public let incomeShare: Double
        public let shortfallShare: Double
        public let targetShares: [Double]
    }

    public static func value(_ quantity: ExactQuantity?) -> Double? {
        quantity.flatMap { number($0.value) }
    }

    public static func spendingScale(_ values: [Double], average: Double?) -> Double {
        let positive = values.filter { $0 > 0 }.sorted(by: >)
        guard let first = positive.first else { return 1 }
        if positive.count > 1, first > positive[1] * 2 {
            let mean = average ?? 0
            return max(max(positive[1], mean), 1)
        }
        return max(first, 1)
    }

    public static func flow(income: ExactQuantity?, expenses: [ExactQuantity], difference: ExactQuantity?) -> Flow? {
        guard let income, let difference, case .money = income.unit,
            difference.unit == income.unit, !income.value.isNegative,
            expenses.allSatisfy({ $0.unit == income.unit && !$0.value.isNegative })
        else { return nil }
        do {
            var targets = expenses.map(\.value)
            let deficit: ExactRational
            if difference.value.isNegative {
                deficit = try difference.value.negated()
            } else {
                deficit = .zero; targets.append(difference.value)
            }
            let total = try targets.reduce(ExactRational.zero) { try $0.adding($1) }
            guard total.isPositive, try income.value.adding(deficit) == total,
                let incomeShare = number(try income.value.divided(by: total)),
                let shortfallShare = number(try deficit.divided(by: total))
            else { return nil }
            var targetShares: [Double] = []
            for target in targets {
                guard let share = number(try target.divided(by: total)), (0...1).contains(share) else { return nil }
                targetShares.append(share)
            }
            return .init(incomeShare: incomeShare, shortfallShare: shortfallShare, targetShares: targetShares)
        } catch { return nil }
    }

    public static func number(_ value: ExactRational) -> Double? {
        if value.isZero { return 0 }
        let numerator = value.canonicalNumerator
        let magnitude = numerator.hasPrefix("-") ? String(numerator.dropFirst()) : numerator
        let denominator = value.canonicalDenominator
        guard let top = significand(magnitude), let bottom = significand(denominator) else { return nil }
        let exponent = magnitude.count - denominator.count
        let sign = value.isNegative ? "-" : ""
        guard let result = Double(sign + String(top / bottom) + "e" + String(exponent)),
            result.isFinite, result != 0
        else { return nil }
        return result
    }

    private static func significand(_ digits: String) -> Double? {
        let prefix = digits.prefix(17)
        return Double(String(prefix.prefix(1)) + "." + String(prefix.dropFirst()))
    }
}
