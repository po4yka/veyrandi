struct FundingContributionCalculation {
    let target: FundingTarget
    let funded: Money
    let input: FundingContributionInput
    let need: Money?

    init(target: FundingTarget, funded: Money, input: FundingContributionInput) throws {
        self.target = target
        self.funded = funded
        self.input = input
        var desired = target.definition.target
        if let reserve = target.definition.minimumReserve {
            try funded.require(currency: reserve.currency)
            if reserve.isPositive, desired == nil || reserve.amount > (desired?.amount ?? .zero) { desired = reserve }
        }
        if let desired {
            try funded.require(currency: desired.currency)
            let remaining = try desired.subtracting(funded)
            need = remaining.isNegative ? Money(.zero, currency: desired.currency) : remaining
        } else {
            need = nil
        }
    }

    func resolve() throws -> FundingContributionResult {
        guard target.metadata.state.isActive else { return .unavailable("inactive funding target") }
        let slots = input.slots.filter { $0 >= input.asOf }
        switch target.definition.policy {
        case .manual: return FundingContributionResult(suggestions: [], unavailable: nil)
        case .fixed(let money):
            try money.require(currency: funded.currency)
            return try fixed(money, slots: slots)
        case .topUp: return try topUp(slots: slots)
        case .amountByDate(let deadline): return try byDate(deadline, slots: slots)
        case .recurring: return try recurring(slots: slots)
        case .recurringContribution(let money, _):
            try money.require(currency: funded.currency)
            return try fixed(money, slots: slots)
        }
    }

    private func topUp(slots: [FinancialDate]) throws -> FundingContributionResult {
        guard let need else { return .unavailable("missing target amount") }
        if need.isZero { return FundingContributionResult(suggestions: [], unavailable: nil) }
        guard let date = slots.first else { return .unavailable("no remaining contribution slot") }
        try need.requireEntryPrecision()
        return FundingContributionResult(suggestions: [FundingContribution(date: date, money: need)], unavailable: nil)
    }

    private func byDate(_ deadline: FinancialDate, slots: [FinancialDate]) throws -> FundingContributionResult {
        guard let need else { return .unavailable("missing target amount") }
        if need.isZero { return FundingContributionResult(suggestions: [], unavailable: nil) }
        guard deadline >= input.asOf else { return .unavailable("past contribution deadline") }
        return try distributed(need, slots: slots.filter { $0 <= deadline })
    }

    private func recurring(slots: [FinancialDate]) throws -> FundingContributionResult {
        if need?.isZero == true { return FundingContributionResult(suggestions: [], unavailable: nil) }
        guard !slots.isEmpty else { return .unavailable("no remaining contribution slot") }
        guard slots.allSatisfy({ input.recurringAmounts[$0] != nil }) else {
            return .unavailable("missing recurring contribution amount")
        }
        let suggestions = try slots.map { date -> FundingContribution in
            guard let money = input.recurringAmounts[date] else {
                throw DomainValidationError.missingReference("recurring contribution")
            }
            try money.require(currency: funded.currency)
            try money.requirePositive()
            try money.requireEntryPrecision()
            return FundingContribution(date: date, money: money)
        }
        return FundingContributionResult(suggestions: suggestions, unavailable: nil)
    }

    private func fixed(_ money: Money, slots: [FinancialDate]) throws -> FundingContributionResult {
        try money.requireEntryPrecision()
        if need?.isZero == true { return FundingContributionResult(suggestions: [], unavailable: nil) }
        guard !slots.isEmpty else { return .unavailable("no remaining contribution slot") }
        return FundingContributionResult(
            suggestions: slots.map { FundingContribution(date: $0, money: money) }, unavailable: nil)
    }

    private func distributed(_ need: Money, slots: [FinancialDate]) throws -> FundingContributionResult {
        if need.isZero { return FundingContributionResult(suggestions: [], unavailable: nil) }
        guard !slots.isEmpty else { return .unavailable("no remaining contribution slot") }
        try need.requireEntryPrecision()
        let count = ExactRational(ExactDecimal(integer: Int64(slots.count)))
        let base = try FundingArithmetic.money(
            ExactRational(need.amount).divided(by: count), currency: need.currency, rounding: .floor)
        var remainder = try need.subtracting(base.multiplied(by: ExactDecimal(integer: Int64(slots.count))))
        let stepText =
            need.currency.minorUnits == 0
            ? "1" : "0." + String(repeating: "0", count: need.currency.minorUnits - 1) + "1"
        let step = try Money(stepText, currency: need.currency)
        let suggestions = try slots.compactMap { date -> FundingContribution? in
            var value = base
            if remainder.isPositive { value = try value.adding(step); remainder = try remainder.subtracting(step) }
            return value.isZero ? nil : FundingContribution(date: date, money: value)
        }
        return FundingContributionResult(suggestions: suggestions, unavailable: nil)
    }
}

struct FundingContributionResult {
    let suggestions: [FundingContribution]
    let unavailable: String?
    static func unavailable(_ reason: String) -> Self { Self(suggestions: [], unavailable: reason) }
}
