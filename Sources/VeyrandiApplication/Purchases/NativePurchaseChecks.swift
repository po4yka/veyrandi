public import Foundation
public import VeyrandiCore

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
        var check = NativePurchaseCheck(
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
        check.independence = try independence(
            price, repeats: input.repeats, inputs: book.settings.independence, rates: todayRates)
        return check
    }

    static func independence(
        _ price: Money, repeats: NativeRepeat?, inputs: NativeIndependenceInputs?, rates: NativeRatesToday
    ) throws -> NativeCheckLine<NativeIndependenceDelay> {
        guard let inputs else { return .unavailable(.noIndependenceInputs) }
        let cost = try repeats.map { try yearly(price, $0) } ?? price
        guard let exact = try rates.exact(cost, in: inputs.currency) else {
            return .unavailable(rates.gap([price.currency], to: inputs.currency))
        }
        return inputs.delay(of: try rates.rounded(exact, to: inputs.currency), yearly: repeats != nil)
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
        let shown = try rates.rounded(after, to: currency)
        let estimated =
            envelope.isEstimated || input.price.currency != currency || MoneyCalculations.quantity(shown) != after
        return .value(.init(envelope: envelope, after: shown, exactAfter: after, isEstimated: estimated))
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
    ) throws -> NativeCheckLine<ExactRational> {
        guard
            case .hours(_, let netPerHour, _) = try NativeWorkRecords.purchaseHours(
                for: Money(.one, currency: job.currency), job: job, on: today)
        else { return .unavailable(.setPayBasis) }
        guard let exact = try rates.exact(price, in: job.currency) else {
            return .unavailable(rates.gap([price.currency], to: job.currency))
        }
        return .value(try exact.value.divided(by: netPerHour.value))
    }

    static func hours(_ price: Money, basis: Money?, rates: NativeRatesToday) throws -> NativeCheckLine<ExactRational> {
        guard let basis, !basis.isZero, !basis.isNegative else { return .unavailable(.setPayBasis) }
        guard let exact = try rates.exact(price, in: basis.currency) else {
            return .unavailable(rates.gap([price.currency], to: basis.currency))
        }
        return .value(try exact.value.divided(by: ExactRational(basis.amount)))
    }
}
