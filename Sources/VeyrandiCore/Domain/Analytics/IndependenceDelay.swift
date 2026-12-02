import Foundation

public enum IndependenceGap: Error, Hashable, Sendable {
    case notFinite
    case negativeSpending
    case negativeCost
    case noSaving
    case noWithdrawalRate
    case returnAtOrBelowTotalLoss
    case unreachable
}

public enum IndependenceCost: Hashable, Sendable {
    case once(Double)
    case yearly(Double)

    var value: Double {
        switch self {
        case .once(let value), .yearly(let value): value
        }
    }
}

public struct IndependenceInputs: Hashable, Sendable {
    public let spending: Double
    public let saving: Double
    public let savings: Double
    public let withdrawalRate: Double
    public let realReturn: Double

    public init(spending: Double, saving: Double, savings: Double, withdrawalRate: Double, realReturn: Double) {
        self.spending = spending
        self.saving = saving
        self.savings = savings
        self.withdrawalRate = withdrawalRate
        self.realReturn = realReturn
    }

    public func after(_ cost: IndependenceCost) -> IndependenceInputs {
        switch cost {
        case .once(let amount):
            .init(
                spending: spending, saving: saving, savings: savings - amount, withdrawalRate: withdrawalRate,
                realReturn: realReturn)
        case .yearly(let amount):
            .init(
                spending: spending + amount, saving: saving - amount, savings: savings,
                withdrawalRate: withdrawalRate, realReturn: realReturn)
        }
    }
}

public struct IndependenceScenario: Hashable, Sendable {
    public let target: Double
    public let years: Double
}

public struct IndependenceDelay: Hashable, Sendable {
    public let inputs: IndependenceInputs
    public let cost: IndependenceCost
    public let without: IndependenceScenario
    public let with: IndependenceScenario

    public var years: Double { with.years - without.years }
}

public enum IndependenceEngine: Sendable {
    public static func delay(
        inputs: IndependenceInputs, cost: IndependenceCost
    ) -> Result<IndependenceDelay, IndependenceGap> {
        guard cost.value.isFinite else { return .failure(.notFinite) }
        guard cost.value >= 0 else { return .failure(.negativeCost) }
        return scenario(inputs).flatMap { without in
            scenario(inputs.after(cost)).map { with in
                IndependenceDelay(inputs: inputs, cost: cost, without: without, with: with)
            }
        }
    }

    public static func scenario(_ inputs: IndependenceInputs) -> Result<IndependenceScenario, IndependenceGap> {
        let (spending, saving, savings, rate, real) = (
            inputs.spending, inputs.saving, inputs.savings, inputs.withdrawalRate, inputs.realReturn
        )
        guard [spending, saving, savings, rate, real].allSatisfy(\.isFinite) else { return .failure(.notFinite) }
        guard spending >= 0 else { return .failure(.negativeSpending) }
        guard saving > 0 else { return .failure(.noSaving) }
        guard rate > 0 else { return .failure(.noWithdrawalRate) }
        guard real > -1 else { return .failure(.returnAtOrBelowTotalLoss) }
        let target = spending / rate
        guard target.isFinite else { return .failure(.notFinite) }
        guard savings < target else { return .success(.init(target: target, years: 0)) }
        guard real != 0 else { return .success(.init(target: target, years: (target - savings) / saving)) }
        let growth = saving + real * savings
        guard growth > 0, real > 0 || target < saving / -real else { return .failure(.unreachable) }
        let years = Foundation.log1p(real * (target - savings) / growth) / Foundation.log1p(real)
        guard years.isFinite else { return .failure(.unreachable) }
        return .success(.init(target: target, years: years))
    }
}
