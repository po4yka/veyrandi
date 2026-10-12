import Foundation

public struct WeightedDistributionValue: Hashable, Sendable {
    public let value: ExactRational
    public let weight: ExactRational
    public init(value: ExactRational, weight: ExactRational) throws {
        guard !weight.isNegative else { throw DomainValidationError.invalidValue("negative distribution weight") }
        self.value = value
        self.weight = weight
    }
}

public struct DistributionPosition: Hashable, Sendable {
    public let below: RationalInterval
    public let equal: RationalInterval?
    public let above: RationalInterval?
}

public struct EmpiricalDistribution: Hashable, Sendable {
    public let observations: [WeightedDistributionValue]
    let ordered: [WeightedDistributionValue]
    let prefixes: [ExactRational]
    let total: ExactRational
    public init(observations: [WeightedDistributionValue]) throws {
        guard !observations.isEmpty, observations.count <= 100000 else {
            throw DomainValidationError.outOfRange("empirical distribution")
        }
        self.observations = observations
        ordered = try observations.sorted { try $0.value.compared(to: $1.value) == .orderedAscending }
        var weights = [ExactRational.zero]
        var sum = ExactRational.zero
        for observation in ordered {
            sum = try sum.adding(observation.weight)
            weights.append(sum)
        }
        guard sum.isPositive else { throw DomainValidationError.invalidValue("zero distribution weight") }
        prefixes = weights
        total = sum
    }

    public func position(of value: ExactRational) throws -> DistributionPosition {
        let lower = try insertion(value, inclusive: false)
        let upper = try insertion(value, inclusive: true)
        let below = try prefixes[lower].divided(by: total)
        let equal = try prefixes[upper].subtracting(prefixes[lower]).divided(by: total)
        let above = try total.subtracting(prefixes[upper]).divided(by: total)
        return try DistributionPosition(
            below: RationalInterval(lower: below, upper: below),
            equal: RationalInterval(lower: equal, upper: equal),
            above: RationalInterval(lower: above, upper: above))
    }

    private func insertion(_ value: ExactRational, inclusive: Bool) throws -> Int {
        var lower = 0
        var upper = ordered.count
        while lower < upper {
            let middle = lower + (upper - lower) / 2
            let order = try ordered[middle].value.compared(to: value)
            if order == .orderedAscending || (inclusive && order == .orderedSame) {
                lower = middle + 1
            } else {
                upper = middle
            }
        }
        return lower
    }
}
