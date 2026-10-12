import Foundation

public struct DistributionThreshold: Hashable, Sendable {
    public let value: ExactRational
    /// Source-approved bounds for strictly below, not an inclusive empirical CDF.
    public let below: RationalInterval
    public init(value: ExactRational, below: RationalInterval) throws {
        guard !below.lower.isNegative, try below.upper.compared(to: .one) != .orderedDescending else {
            throw DomainValidationError.invalidValue("threshold rank")
        }
        self.value = value
        self.below = below
    }
}

public enum DistributionTailPolicy: Hashable, Sendable { case unavailable, sourcePermitsOneSidedBounds }

public struct ThresholdDistribution: Hashable, Sendable {
    public let thresholds: [DistributionThreshold]
    public let tailPolicy: DistributionTailPolicy
    public init(thresholds: [DistributionThreshold], tailPolicy: DistributionTailPolicy = .unavailable) throws {
        guard !thresholds.isEmpty, thresholds.count <= 100000 else {
            throw DomainValidationError.outOfRange("distribution thresholds")
        }
        for (previous, next) in zip(thresholds, thresholds.dropFirst()) {
            guard try previous.value.compared(to: next.value) != .orderedDescending,
                try previous.below.lower.compared(to: next.below.lower) != .orderedDescending,
                try previous.below.upper.compared(to: next.below.upper) != .orderedDescending
            else {
                throw DomainValidationError.invalidValue("threshold ordering")
            }
        }
        self.thresholds = thresholds
        self.tailPolicy = tailPolicy
    }

    public func position(of value: ExactRational) throws -> DistributionPosition? {
        let lower = try insertion(value, inclusive: false)
        let upper = try insertion(value, inclusive: true)
        if lower < upper {
            return try position(lower: thresholds[lower].below.lower, upper: thresholds[upper - 1].below.upper)
        }
        if lower > 0 && lower < thresholds.count {
            return try position(lower: thresholds[lower - 1].below.lower, upper: thresholds[lower].below.upper)
        }
        guard tailPolicy == .sourcePermitsOneSidedBounds else { return nil }
        if lower == 0 { return try position(lower: .zero, upper: thresholds[0].below.upper) }
        return try position(lower: thresholds[thresholds.count - 1].below.lower, upper: .one)
    }

    private func position(lower: ExactRational, upper: ExactRational) throws -> DistributionPosition {
        try DistributionPosition(below: RationalInterval(lower: lower, upper: upper), equal: nil, above: nil)
    }

    private func insertion(_ value: ExactRational, inclusive: Bool) throws -> Int {
        var lower = 0
        var upper = thresholds.count
        while lower < upper {
            let middle = lower + (upper - lower) / 2
            let order = try thresholds[middle].value.compared(to: value)
            if order == .orderedAscending || (inclusive && order == .orderedSame) {
                lower = middle + 1
            } else {
                upper = middle
            }
        }
        return lower
    }
}

public enum StatisticalDistribution: Hashable, Sendable {
    case empirical(EmpiricalDistribution)
    case thresholds(ThresholdDistribution)
    public func position(of value: ExactRational) throws -> DistributionPosition? {
        switch self {
        case .empirical(let distribution): try distribution.position(of: value)
        case .thresholds(let distribution): try distribution.position(of: value)
        }
    }
}
