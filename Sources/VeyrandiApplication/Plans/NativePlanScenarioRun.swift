import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativePlanScenarioPoint: Hashable, Sendable, Identifiable {
    public let date: FinancialDate
    public let balance: Money
    public var id: FinancialDate { date }
}

/// A dated balance path. It is an estimate from the stated inputs, not a statement that a purchase is safe.
public struct NativePlanScenarioResult: Hashable, Sendable {
    public let start: Money
    public let points: [NativePlanScenarioPoint]
    public let minimum: Money
    public let end: Money
    /// How far the lowest balance falls below the floor.
    public let shortfall: Money
    /// False when an undated stage or receipt, a missing balance, or a missing rate left something out.
    public let complete: Bool
}

/// The day, the exchange rates and the currency that a scenario run reports in.
public struct NativePlanScenarioMarket: Sendable {
    public let cutoff: FinancialDate
    public let rates: [ExchangeRateBasis]
    public let reporting: Currency

    public init(cutoff: FinancialDate, rates: [ExchangeRateBasis], reporting: Currency) {
        self.cutoff = cutoff
        self.rates = rates
        self.reporting = reporting
    }
}

public enum NativePlanScenarioRun {
    public static func evaluate(
        _ scenario: NativePlanScenario, plan: NativePlan, plans: [NativePlan], read: FinancialEngineRead,
        market: NativePlanScenarioMarket
    ) throws -> NativePlanScenarioResult {
        let (cutoff, rates, reporting) = (market.cutoff, market.rates, market.reporting)
        func money(_ quantity: ExactQuantity) throws -> Money {
            try MoneyCalculations.quantize(quantity, using: .init(scale: reporting.minorUnits)).money
        }
        let spaceID = read.ledger.spaceID
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: plan.createdAt)
        let end = try NativePayInPartsSchedule.month(cutoff, plus: scenario.horizonMonths)
        let horizon = try FinancialDateRange(start: cutoff, end: end)
        var records = ForecastRecords()
        records.rates = try NativeGoalAnalysis.selectedRates(rates, cutoff: cutoff)
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: reporting, rates: records.rates)
        // The floor is entered in the reporting currency of that day; after a change of it, the rates convert it.
        // A floor of zero needs no rate.
        let stated = scenario.floor.amount.isZero ? Money(.zero, currency: reporting) : scenario.floor
        guard let floor = try context.converted(stated).map(money) else {
            throw DomainValidationError.missingReference("scenario floor rate")
        }
        var complete = try appendObligations(scenario, plan: plan, plans: plans, to: &records, metadata: metadata)
        complete =
            try appendUnstagedCosts(
                scenario, plan: plan, plans: plans, to: &records, read: read, market: market, metadata: metadata)
            && complete
        complete =
            try appendSubscriptions(
                read.ledger.planning.subscriptions, to: &records, horizon: horizon, metadata: metadata) && complete
        for receipt in scenario.receipts {
            guard let date = receipt.date else {
                complete = false
                continue
            }
            records.assumptions.append(
                try ForecastAssumption(id: receipt.id, metadata: metadata, money: receipt.amount, date: date))
        }
        let run = try ForecastRun.evaluate(
            read: read.forecastRead(
                cutoff: cutoff, horizon: horizon, reportingCurrency: reporting, records: records,
                balanceFloor: floor),
            currentReadBasis: read.basis)
        let path = run.reportingPath
        let points = try path.points.map { NativePlanScenarioPoint(date: $0.date, balance: try money($0.balance)) }
        let start = try money(path.initial)
        let minimum = try money(path.minimum)
        let floorGap = try floor.subtracting(minimum)
        return .init(
            start: start, points: points, minimum: minimum, end: points.last?.balance ?? start,
            shortfall: floorGap.amount.isNegative ? Money(.zero, currency: reporting) : floorGap,
            complete: complete && run.isComplete)
    }

    /// The unpaid stages of the active plans and of this plan. False when an undated stage was left out.
    private static func appendObligations(
        _ scenario: NativePlanScenario, plan: NativePlan, plans: [NativePlan], to records: inout ForecastRecords,
        metadata: RecordMetadata
    ) throws -> Bool {
        var complete = true
        let others = plans.filter { $0.id != plan.id && $0.status == .active && !$0.archived }
        for item in others + [plan] {
            let owner = ScopedReference<PlannedSpending>(spaceID: metadata.spaceID, id: .init(item.id))
            for stage in item.stages where !item.waivedStages.contains(stage.id) {
                let paid = try item.payments.filter { $0.stage == stage.id && $0.role == .payment }
                    .reduce(Money(.zero, currency: stage.amount.currency)) { try $0.adding($1.amount) }
                let left = try stage.amount.subtracting(paid)
                guard !left.amount.isNegative, !left.amount.isZero else { continue }
                let moved = item.id == plan.id ? scenario.stageDates[stage.id] : nil
                guard let due = moved ?? stage.dueDate else {
                    complete = false
                    continue
                }
                records.obligations.append(
                    try Obligation(
                        id: .init(stage.id.rawValue), metadata: metadata,
                        terms: .init(direction: .payable, due: left, dueDate: due, owner: .plan(owner))))
            }
        }
        return complete
    }

    /// A plan with no stage has no payment schedule, so its amount still to pay is one payment on its
    /// target date. This plan counts the option of the scenario. False when the date or the amount is unknown.
    private static func appendUnstagedCosts(  // swiftlint:disable:this function_parameter_count
        _ scenario: NativePlanScenario, plan: NativePlan, plans: [NativePlan], to records: inout ForecastRecords,
        read: FinancialEngineRead, market: NativePlanScenarioMarket, metadata: RecordMetadata
    ) throws -> Bool {
        var complete = true
        var subject = plan
        subject.selectedOption = scenario.option ?? plan.selectedOption
        let others = plans.filter { $0.id != plan.id && $0.status == .active && !$0.archived }
        for item in others + [subject] where item.stages.isEmpty {
            // A plan with no amount at all has nothing to leave out.
            guard item.estimate != nil || !item.selectedCosts.isEmpty else { continue }
            let figures = try NativePlanAnalysis.evaluate(
                item, read: read, cutoff: market.cutoff, rates: market.rates, reporting: market.reporting)
            guard figures.cost.complete, let left = figures.stillToPay, let due = item.targetDate else {
                complete = false
                continue
            }
            guard !left.amount.isZero else { continue }
            let owner = ScopedReference<PlannedSpending>(spaceID: metadata.spaceID, id: .init(item.id))
            records.obligations.append(
                try Obligation(
                    id: .init(item.id), metadata: metadata,
                    terms: .init(direction: .payable, due: left, dueDate: due, owner: .plan(owner))))
        }
        return complete
    }

    /// A subscription payment appears once, from its own schedule. An unknown price leaves the path incomplete.
    private static func appendSubscriptions(
        _ subscriptions: [SubscriptionPlan], to records: inout ForecastRecords, horizon: FinancialDateRange,
        metadata: RecordMetadata
    ) throws -> Bool {
        var complete = true
        for plan in subscriptions {
            guard plan.subscription.metadata.state.isActive else { continue }
            let slots = try ObligationCalendar.expand(rule: plan.rule, terms: plan.recurrences, within: horizon)
            for slot in slots where horizon.contains(slot.dueDate) {
                switch slot.state {
                case .planned, .existing(.pending), .existing(.failed): break
                default: continue
                }
                let price = plan.terms.first {
                    $0.metadata.state.hasFinancialEffect && $0.effective.contains(slot.key.slot)
                }
                guard let due = slot.amountOverride ?? price?.charge.target else {
                    complete = false
                    continue
                }
                let seed = "\(plan.subscription.id.rawValue):\(slot.key.slot)"
                let hash = Array(SHA256.hash(data: Data(seed.utf8)))
                let id = UUID(
                    uuid: (
                        hash[0], hash[1], hash[2], hash[3], hash[4], hash[5], hash[6], hash[7], hash[8], hash[9],
                        hash[10], hash[11], hash[12], hash[13], hash[14], hash[15]
                    ))
                records.obligations.append(
                    try Obligation(
                        id: .init(id), metadata: metadata,
                        terms: .init(direction: .payable, due: due, dueDate: slot.dueDate)))
            }
        }
        return complete
    }

    /// Applies the dates and option of a scenario after a review. It creates no payment and no funding.
    public static func apply(
        _ scenario: NativePlanScenario, to plan: NativePlan, at instant: Date
    ) throws -> NativePlan {
        var next = plan
        next.stages = plan.stages.map { stage in
            var stage = stage
            if let date = scenario.stageDates[stage.id] { stage.dueDate = date }
            return stage
        }
        if let option = scenario.option { next.selectedOption = option }
        next.updatedAt = max(instant, plan.createdAt)
        try NativeLifeRules.validate(next)
        return next
    }
}
