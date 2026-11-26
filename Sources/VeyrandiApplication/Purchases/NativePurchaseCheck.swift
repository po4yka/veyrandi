public import Foundation
public import VeyrandiCore

public enum NativeCheckGap: Hashable, Sendable {
    case chooseCategory
    case noBudget
    case noCurrentPeriod
    case missingRate(NativeMissingRate)
    case currencySettingsUnavailable
    case setPayBasis
    case noSaving
    case noGoal
    case noSavingRate(String)
    case parts(NativePayInPartsGap)
}

public enum NativeCheckLine<Value: Hashable & Sendable>: Hashable, Sendable {
    case value(Value)
    case unavailable(NativeCheckGap)
}

extension NativeCheckLine {
    public var missingRate: NativeMissingRate? {
        if case .unavailable(.missingRate(let rate)) = self { return rate }
        return nil
    }
}

public enum NativeRepeat: String, Hashable, Sendable, CaseIterable { case weekly, monthly, yearly }

public struct NativeEnvelope: Hashable, Sendable {
    public let name: String
    public let period: FinancialDateRange
    public let remaining: Money
    public let exactRemaining: ExactQuantity
}

public struct NativeEnvelopeAfter: Hashable, Sendable {
    public let envelope: NativeEnvelope
    public let after: Money
    public let exactAfter: ExactQuantity
}

public struct NativeAllowanceAfter: Hashable, Sendable {
    public let days: Int
    public let before: Money
    public let perDay: Money
    public let shortBy: Money?

    public init(days: Int, before: Money, perDay: Money, shortBy: Money? = nil) {
        self.days = days; self.before = before; self.perDay = perDay; self.shortBy = shortBy
    }
}

public struct NativeSavingTime: Hashable, Sendable {
    public let months: ExactDecimal
    public let perMonth: Money
    public let period: FinancialDateRange

    public init(months: ExactDecimal, perMonth: Money, period: FinancialDateRange) {
        self.months = months; self.perMonth = perMonth; self.period = period
    }
}

public struct NativeRepeatedCost: Hashable, Sendable {
    public let years: Int
    public let total: Money
}

public struct NativeGoalDelay: Hashable, Sendable {
    public let goal: String
    public let days: Int
    public let perDay: Money

    public init(goal: String, days: Int, perDay: Money) {
        self.goal = goal; self.days = days; self.perDay = perDay
    }
}

public struct NativeMissingRate: Hashable, Sendable {
    public let sources: [Currency]
    public let target: Currency
    public let asOf: FinancialDate
}

public enum NativeNetTotal: Hashable, Sendable {
    case value(Money)
    case missingRate(NativeMissingRate)
    case currencySettingsUnavailable
}

public struct NativeSimilarPurchases: Hashable, Sendable {
    public let count: Int
    public let total: NativeNetTotal
}

public struct NativePurchaseCheck: Hashable, Sendable {
    public let price: Money
    public let envelope: NativeCheckLine<NativeEnvelopeAfter>
    public let allowance: NativeCheckLine<NativeAllowanceAfter>
    public let workHours: NativeCheckLine<ExactDecimal>
    public let goalDelay: NativeCheckLine<NativeGoalDelay>
    public let similar: NativeCheckLine<NativeSimilarPurchases>
    public let yearlyCost: Money?
    public let parts: NativeCheckLine<NativePayInPartsPreview>?
    public let wait: NativeCheckLine<NativeRequiredWait>
    public var savingTime: NativeCheckLine<NativeSavingTime> = .unavailable(.noSaving)
    public var repeatedCosts: [NativeRepeatedCost] = []
    public var waitDays: NativeCheckLine<Int> {
        switch wait {
        case .value(let wait): .value(wait.days)
        case .unavailable(let gap): .unavailable(gap)
        }
    }

    public func missingRate(includingTotal: Bool) -> NativeMissingRate? {
        var total: NativeMissingRate?
        if includingTotal, case .value(let value) = similar, case .missingRate(let rate) = value.total { total = rate }
        return envelope.missingRate ?? workHours.missingRate ?? goalDelay.missingRate ?? total
            ?? savingTime.missingRate ?? waitDays.missingRate
    }
}

public struct NativePurchaseCheckInput: Hashable, Sendable {
    public var price: Money
    public var category: EntityID<VeyrandiCore.Category>?
    public var payees: Set<EntityID<Counterparty>>
    public var reportingCurrency: Currency?
    public var repeats: NativeRepeat?
    public var parts: NativePayInParts?
    public var payJob: NativeJob?

    public init(
        price: Money, category: EntityID<VeyrandiCore.Category>? = nil, payees: Set<EntityID<Counterparty>> = [],
        reportingCurrency: Currency? = nil, repeats: NativeRepeat? = nil, parts: NativePayInParts? = nil,
        payJob: NativeJob? = nil
    ) {
        self.payJob = payJob
        self.price = price
        self.category = category
        self.payees = payees
        self.reportingCurrency = reportingCurrency
        self.repeats = repeats
        self.parts = parts
    }
}

public enum NativePurchaseChecks {
    public static let similarDays = 90

    public static func evaluate(  // swiftlint:disable:this function_parameter_count
        _ input: NativePurchaseCheckInput, read: FinancialEngineRead, rates: [ExchangeRateBasis]?,
        book: NativePurchaseBook, today: FinancialDate, commitments now: Date
    ) throws -> NativePurchaseCheck {
        let price = input.price
        let todayRates = try NativeRatesToday.forPurchase(
            price: price, read: read, rates: rates, reportingCurrency: input.reportingCurrency, today: today)
        let envelope = try envelopeLine(input, read: read, rates: todayRates, today: today)
        return .init(
            price: price, envelope: envelope, allowance: try allowanceLine(envelope, today: today),
            workHours: try input.payJob.map { try hours(price, job: $0, today: today, rates: todayRates) }
                ?? hours(price, basis: book.settings.payPerHour, rates: todayRates),
            goalDelay: try goalDelay(price, read: read, rates: todayRates, today: today),
            similar: try similar(input, read: read, rates: todayRates, today: today),
            yearlyCost: try input.repeats.map { try yearly(price, $0) },
            parts: try input.parts.map { terms in
                switch try NativePayInPartsSchedule.preview(price: price, terms: terms) {
                case .success(let preview): .value(preview)
                case .failure(let gap): .unavailable(.parts(gap))
                }
            },
            wait: try NativeCommitments.wait(
                for: price, commitments: book.commitments, tiers: book.settings.waitTiers, rates: todayRates, at: now),
            savingTime: try savingTime(price, read: read, rates: todayRates, today: today),
            repeatedCosts: try input.repeats.map { repeats in
                let year = try yearly(price, repeats)
                return try [1, 5, 10].map {
                    NativeRepeatedCost(years: $0, total: try year.multiplied(by: ExactDecimal(integer: Int64($0))))
                }
            } ?? [])
    }

    static func savingTime(
        _ price: Money, read: FinancialEngineRead, rates: NativeRatesToday, today: FinancialDate
    ) throws -> NativeCheckLine<NativeSavingTime> {
        let target = rates.reportingCurrency
        let monthStart = try FinancialDate(year: today.year, month: today.month, day: 1)
        let end = try monthStart.adding(days: -1)
        var start = monthStart
        for _ in 0..<3 {
            let previous = try start.adding(days: -1)
            start = try FinancialDate(year: previous.year, month: previous.month, day: 1)
        }
        let window = try FinancialDateRange(start: start, end: end)
        var sum = ExactQuantity(value: .zero, unit: .money(target))
        var missing: Set<Currency> = []
        for event in read.ledger.events
        where event.metadata.state.hasFinancialEffect && window.contains(event.dates.financialDate) {
            for component in event.components {
                let flow = try ReportFlow.kind(component: component, movements: event.movements)
                guard flow.income || flow.expense || flow.refund else { continue }
                guard let value = try rates.exact(component.amount, in: target) else {
                    missing.insert(component.amount.currency)
                    continue
                }
                sum = try flow.expense ? sum.subtracting(value) : sum.adding(value)
            }
        }
        guard missing.isEmpty else { return .unavailable(rates.gap(Array(missing), to: target)) }
        let perMonth = try sum.scaled(by: ExactRational(numerator: .one, denominator: ExactDecimal(integer: 3)))
        guard perMonth.value.isPositive else { return .unavailable(.noSaving) }
        guard let exact = try rates.exact(price, in: target) else {
            return .unavailable(rates.gap([price.currency], to: target))
        }
        let months = try exact.value.divided(by: perMonth.value).quantized(using: DecimalQuantization(scale: 1))
        return .value(
            .init(months: months.value, perMonth: try rates.rounded(perMonth, to: target), period: window))
    }

    public static func envelopeLine(
        _ input: NativePurchaseCheckInput, read: FinancialEngineRead, rates: NativeRatesToday, today: FinancialDate
    ) throws -> NativeCheckLine<NativeEnvelopeAfter> {
        guard let category = input.category else { return .unavailable(.chooseCategory) }
        let envelope: NativeEnvelope
        switch try NativePurchaseEnvelopes.line(for: category, read: read, rates: rates.settingsRates, today: today) {
        case .value(let found): envelope = found
        case .unavailable(let gap): return .unavailable(gap)
        }
        let currency = envelope.remaining.currency
        guard let price = try rates.exact(input.price, in: currency) else {
            return .unavailable(rates.gap([input.price.currency], to: currency))
        }
        let after = try envelope.exactRemaining.subtracting(price)
        return .value(.init(envelope: envelope, after: try rates.rounded(after, to: currency), exactAfter: after))
    }

    public static func allowanceLine(
        _ envelope: NativeCheckLine<NativeEnvelopeAfter>, today: FinancialDate
    ) throws -> NativeCheckLine<NativeAllowanceAfter> {
        guard case .value(let value) = envelope else {
            if case .unavailable(let gap) = envelope { return .unavailable(gap) }
            return .unavailable(.noBudget)
        }
        let result = try DailyAllowance.evaluate(
            capacity: value.exactAfter, today: today, period: value.envelope.period)
        let prior = try DailyAllowance.evaluate(
            capacity: value.envelope.exactRemaining, today: today, period: value.envelope.period)
        guard let quantity = result.allowance, let before = prior.allowance else {
            return .unavailable(.noCurrentPeriod)
        }
        let policy = try DecimalQuantization(scale: value.after.currency.minorUnits)
        func money(_ quantity: ExactQuantity) throws -> Money {
            try MoneyCalculations.quantize(quantity, using: policy).money
        }
        let short = try money(result.deficit)
        return .value(
            .init(
                days: result.days, before: try money(before), perDay: try money(quantity),
                shortBy: short.isZero ? nil : short))
    }

    static func goalDelay(
        _ price: Money, read: FinancialEngineRead, rates: NativeRatesToday, today: FinancialDate
    ) throws -> NativeCheckLine<NativeGoalDelay> {
        let planning = read.ledger.planning
        let goals = planning.goals.compactMap { goal -> (SavingsGoal, FundingTarget)? in
            guard goal.metadata.state.isActive,
                let target = planning.targets.first(where: { $0.id == goal.target.id }), target.metadata.state.isActive
            else { return nil }
            return (goal, target)
        }
        func deadline(_ target: FundingTarget) -> FinancialDate? {
            if case .amountByDate(let date) = target.definition.policy, date >= today { return date }
            return nil
        }
        let ordered = goals.sorted { lhs, rhs in
            switch (deadline(lhs.1), deadline(rhs.1)) {
            case (let left?, let right?) where left != right: left < right
            case (.some, nil): true
            case (nil, .some): false
            default: lhs.1.name < rhs.1.name
            }
        }
        guard let (goal, target) = ordered.first else { return .unavailable(.noGoal) }
        guard let date = deadline(target), let currency = target.definition.target?.currency else {
            return .unavailable(.noSavingRate(target.name))
        }
        let progress = try NativeGoalAnalysis.evaluate(
            goalID: goal.id, read: read, cutoff: today, rates: rates.settingsRates ?? [])
        guard let needed = progress.progress.value?.needed, needed.value.isPositive else {
            return .unavailable(.noSavingRate(target.name))
        }
        guard let exact = try rates.exact(price, in: currency) else {
            return .unavailable(rates.gap([price.currency], to: currency))
        }
        let days = ExactRational(ExactDecimal(integer: Int64(today.days(to: date) + 1)))
        let perDay = try needed.value.divided(by: days)
        let delay = try exact.value.divided(by: perDay)
            .quantized(using: DecimalQuantization(scale: 0, rounding: .ceiling))
        guard let count = Int(delay.value.canonicalString) else { return .unavailable(.noSavingRate(target.name)) }
        let rate = try MoneyCalculations.quantize(
            ExactQuantity(value: perDay, unit: needed.unit), using: DecimalQuantization(scale: currency.minorUnits))
        return .value(.init(goal: target.name, days: count, perDay: rate.money))
    }

    static func hours(
        _ price: Money, job: NativeJob, today: FinancialDate, rates: NativeRatesToday
    ) throws -> NativeCheckLine<ExactDecimal> {
        guard
            case .hours(_, let netPerHour, _) = try NativeWorkRecords.purchaseHours(
                for: Money(.one, currency: job.currency), job: job, on: today)
        else { return .unavailable(.setPayBasis) }
        guard let exact = try rates.exact(price, in: job.currency) else {
            return .unavailable(rates.gap([price.currency], to: job.currency))
        }
        let quotient = try exact.value.divided(by: netPerHour.value)
        return .value(try quotient.quantized(using: DecimalQuantization(scale: 1)).value)
    }

    static func hours(_ price: Money, basis: Money?, rates: NativeRatesToday) throws -> NativeCheckLine<ExactDecimal> {
        guard let basis, !basis.isZero, !basis.isNegative else { return .unavailable(.setPayBasis) }
        guard let exact = try rates.exact(price, in: basis.currency) else {
            return .unavailable(rates.gap([price.currency], to: basis.currency))
        }
        let quotient = try exact.value.divided(by: ExactRational(basis.amount))
        return .value(try quotient.quantized(using: DecimalQuantization(scale: 1)).value)
    }
}

public enum NativePurchaseEnvelopes {
    static func line(
        for category: EntityID<VeyrandiCore.Category>, read: FinancialEngineRead, rates: [ExchangeRateBasis]?,
        today: FinancialDate
    ) throws -> NativeCheckLine<NativeEnvelope> {
        for plan in plans(covering: category, read: read) {
            if let found = try reading(plan, read: read, rates: rates, today: today) { return found }
        }
        return .unavailable(.noBudget)
    }

    private static func plans(
        covering category: EntityID<VeyrandiCore.Category>, read: FinancialEngineRead
    ) -> [BudgetPlan] {
        read.ledger.planning.budgets.filter { plan in
            let covers = plan.rules.contains { rule in rule.selection.categories.contains { $0.id == category } }
            return plan.budget.metadata.state.isActive && plan.budget.definition.mode == .expenseLimit && covers
        }
    }

    private static func reading(
        _ plan: BudgetPlan, read: FinancialEngineRead, rates: [ExchangeRateBasis]?, today: FinancialDate
    ) throws -> NativeCheckLine<NativeEnvelope>? {
        guard let period = NativeBudgetPace.currentPeriod(in: plan, today: today) else { return nil }
        let pace = try NativeBudgetPace.make(plan: plan, period: period, read: read, today: today, rates: rates ?? [])
        if let remaining = pace.remaining {
            return .value(
                .init(
                    name: plan.budget.definition.name, period: pace.period, remaining: remaining.money,
                    exactRemaining: remaining.exact))
        }
        let evaluation = try NativeBudgetAnalysis.evaluate(plan, read: read, cutoff: today, rates: rates ?? [])
        let calculations = evaluation.calculation.value ?? []
        guard let missing = missingRates(plan, period: period, calculations: calculations) else { return nil }
        let currency = plan.budget.definition.currency
        let todayRates = try NativeRatesToday(read: read, rates: rates, today: today, reportingCurrency: currency)
        return .unavailable(todayRates.gap(missing, to: currency))
    }

    private static func missingRates(
        _ plan: BudgetPlan, period: BudgetPeriod, calculations: [BudgetPeriodCalculation]
    ) -> [Currency]? {
        guard var index = calculations.firstIndex(where: { $0.period == period.id }) else { return nil }
        let limits = plan.periods.reduce(into: [EntityID<BudgetPeriod>: Money?]()) { $0[$1.id] = $1.definition.limit }
        var missing: Set<Currency> = []
        while true {
            let calculation = calculations[index]
            let causes = calculation.gapCauses
            guard !causes.hasOther else { return nil }
            missing.formUnion(causes.missingRates)
            guard causes.capacityUnknown else { break }
            guard index > 0, limits[calculation.period] ?? nil != nil else { return nil }
            index -= 1
        }
        return missing.isEmpty ? nil : Array(missing)
    }

    public static func payees(named name: String, in ledger: LedgerBook) -> Set<EntityID<Counterparty>> {
        let name = name.lowercased()
        return Set(ledger.catalog.counterparties.filter { $0.name.lowercased() == name }.map(\.id))
    }

    public static func category(forMerchant merchant: String, ledger: LedgerBook) -> EntityID<VeyrandiCore.Category>? {
        let payees = payees(named: merchant, in: ledger)
        guard !payees.isEmpty else { return nil }
        let events = ledger.events.filter { $0.metadata.state.isActive }.sorted {
            $0.dates.financialDate > $1.dates.financialDate
        }
        for event in events {
            for component in event.components where component.purpose == .expense {
                guard let payee = component.counterparty?.id, payees.contains(payee) else { continue }
                let split = event.content.classifications.first { $0.component.id == component.id }
                if let category = split?.category?.id { return category }
            }
        }
        return nil
    }
}
