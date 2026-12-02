public import VeyrandiCore

public struct NativeIndependenceInputs: Hashable, Sendable {
    public let spending: Money
    public let saving: Money
    public let savings: Money
    public let withdrawalPercent: ExactDecimal
    public let realReturnPercent: ExactDecimal

    public init(
        spending: Money, saving: Money, savings: Money, withdrawalPercent: ExactDecimal,
        realReturnPercent: ExactDecimal
    ) throws {
        guard saving.currency == spending.currency, savings.currency == spending.currency else {
            throw DomainValidationError.invalidValue("one currency for the independence inputs required")
        }
        self.spending = spending
        self.saving = saving
        self.savings = savings
        self.withdrawalPercent = withdrawalPercent
        self.realReturnPercent = realReturnPercent
    }

    public var currency: Currency { spending.currency }

    public var scenario: IndependenceInputs {
        IndependenceInputs(
            spending: spending.amount.doubleApproximation, saving: saving.amount.doubleApproximation,
            savings: savings.amount.doubleApproximation, withdrawalRate: withdrawalPercent.doubleApproximation / 100,
            realReturn: realReturnPercent.doubleApproximation / 100)
    }

    public func delay(of cost: Money, yearly: Bool) -> NativeCheckLine<NativeIndependenceDelay> {
        guard cost.currency == currency else { return .unavailable(.noIndependenceInputs) }
        let amount = cost.amount.doubleApproximation
        switch IndependenceEngine.delay(inputs: scenario, cost: yearly ? .yearly(amount) : .once(amount)) {
        case .success(let delay): return .value(.init(inputs: self, cost: cost, yearly: yearly, delay: delay))
        case .failure(let gap): return .unavailable(.independence(gap))
        }
    }
}

public struct NativeIndependenceDelay: Hashable, Sendable {
    public let inputs: NativeIndependenceInputs
    public let cost: Money
    public let yearly: Bool
    public let delay: IndependenceDelay
}
