public import VeyrandiCore

public struct NativeGoalEvaluation: Hashable, Sendable {
    public let source: NativeGoalSource
    public let funding: FundingRun
    public let progress: GoalProgress.Result
    public let isEstimated: Bool
    public let poolIsEstimated: Bool
    public init(
        source: NativeGoalSource, funding: FundingRun, progress: GoalProgress.Result,
        isEstimated: Bool, poolIsEstimated: Bool
    ) {
        self.source = source; self.funding = funding; self.progress = progress
        self.isEstimated = isEstimated; self.poolIsEstimated = poolIsEstimated
    }

    public func compactPercent() throws -> ExactDecimal? {
        guard case .complete = progress.coverage else { return nil }
        return try progress.value?.ratio.map {
            try $0.multiplied(by: ExactRational(ExactDecimal("100")))
                .quantized(using: .init(scale: 0, rounding: .floor)).value
        }
    }
}

public enum NativeGoalAnalysis {
    public static func evaluate(
        goalID: EntityID<SavingsGoal>, read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis]
    ) throws -> NativeGoalEvaluation {
        guard let goal = read.ledger.planning.goals.first(where: { $0.id == goalID }),
            let target = read.ledger.planning.targets.first(where: { $0.id == goal.target.id }),
            let currency = target.definition.target?.currency
        else { throw DomainValidationError.missingReference("goal target money") }
        let selected = try selectedRates(rates, cutoff: cutoff)
        var records = FundingRecords()
        records.targets = read.ledger.planning.targets; records.allocations = read.ledger.planning.allocations
        records.uses = read.ledger.planning.uses; records.reassignments = read.ledger.planning.reassignments
        records.rates = selected
        let captured = try read.fundingRead(cutoff: cutoff, reportingCurrency: currency, records: records)
        let funding = try FundingEngine.evaluate(read: captured, currentReadBasis: read.basis)
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: currency, rates: selected)
        let result = try GoalProgress.evaluate(
            goal: goal, target: target, funding: funding, context: context, current: read.basis)
        let converted = records.allocations.contains { allocation in
            allocation.target == goal.target
                && funding.outstanding[allocation.id].map { !$0.isZero && $0.currency != currency } == true
        }
        let poolConverted =
            funding.backing.contains { !$0.balance.isZero && $0.balance.currency != currency }
            || funding.outstanding.values.contains { !$0.isZero && $0.currency != currency }
        let quantities = [result.value?.funded, result.value?.needed, result.value?.overfunded].compactMap { $0 }
        let rounded = try quantities.contains { quantity in
            try MoneyCalculations.quantize(quantity, using: .init(scale: currency.minorUnits)).quantization.wasRounded
        }
        return try .init(
            source: .init(goal: goal, target: target), funding: funding, progress: result,
            isEstimated: converted || rounded, poolIsEstimated: poolConverted || rounded)
    }

    static func selectedRates(
        _ rates: [ExchangeRateBasis], cutoff: FinancialDate
    ) throws -> [ExchangeRateBasis] {
        let pairs = Set(rates.map(\.pair)).sorted {
            if $0.source.code != $1.source.code { return $0.source.code < $1.source.code }
            return $0.destination.code < $1.destination.code
        }
        var selected: [ExchangeRateBasis] = []
        for pair in pairs {
            let resolved = try ExchangeSelection.select(pair: pair, asOf: cutoff, rates: rates)
            guard let value = resolved?.observation else { continue }
            if selected.contains(where: { $0.id == value.id }) { continue }
            selected.append(value)
        }
        return selected
    }
}
