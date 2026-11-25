import Foundation

struct DebtPayoffState {
    let request: DebtPayoffRequest
    let context: FinancialCalculationContext
    let reportingMultipliers: [ExactRational]
    var balances: [ExactRational]
    var interests: [ExactRational]
    var fees: [ExactRational]
    var credits: [ExactRational]
    var payments: [DebtPayoffPayment] = []
    var negative: Set<ScopedReference<Debt>> = []
    var shortfall: Set<ScopedReference<Debt>> = []
    var gaps: [String] = []
    let requestDates: Set<FinancialDate>
    let acceptedByDate: [[FinancialDate: [DatedDebtSettlement]]]
    let timelineDates: [FinancialDate]
    let lastEffectDate: FinancialDate?
    let feeCharges: [[FinancialDate: ExactRational]]
    var segmentStarts: [FinancialDate]
    var segmentInterest: [ExactRational]
    var amortizationSnapshot: [ExactRational]
    var acceptedReduction: [ExactRational]

    init(request: DebtPayoffRequest, context: FinancialCalculationContext) throws {
        self.request = request
        self.context = context
        reportingMultipliers = try request.loans.map { loan in
            guard let unit = try context.converted(Money(.one, currency: loan.minimum.currency)) else {
                throw DomainValidationError.missingReference("payoff FX")
            }
            return unit.value
        }
        try DebtPortfolioValidation.validateActualCaps(request.loans.map(\.input))
        var positions: [DebtPosition] = []
        for loan in request.loans {
            guard loan.input.debt.definition.direction == .owed else {
                throw DomainValidationError.invalidValue("payoff receivable")
            }
            let result = try DebtEngine.evaluate(loan.input, context: context, currentBasis: context.basis)
            guard let position = result.value else { throw DomainValidationError.invalidValue("payoff debt") }
            positions.append(position)
        }
        balances = positions.map { $0.principal.value }
        interests = positions.map { CapitalArithmetic.positive($0.interest.value) }
        fees = positions.map { CapitalArithmetic.positive($0.fees.value) }
        credits = positions.map { $0.overpayment.value }
        requestDates = Set(request.dates)
        let schedule = try DebtPayoffSchedule(request: request, cutoff: context.cutoff)
        acceptedByDate = schedule.acceptedByDate
        timelineDates = schedule.timelineDates
        lastEffectDate = schedule.lastEffectDate
        feeCharges = schedule.feeCharges
        segmentStarts = Array(repeating: context.cutoff, count: request.loans.count)
        segmentInterest = Array(repeating: .zero, count: request.loans.count)
        amortizationSnapshot = try zip(balances, interests).map { try $0.adding($1) }
        acceptedReduction = Array(repeating: .zero, count: request.loans.count)
        if case .priority(let references) = request.strategy {
            try PlanningValidation.unique(references)
            guard Set(references) == Set(request.loans.map { reference($0) }) else {
                throw DomainValidationError.invalidValue("payoff priority")
            }
        }
    }

    mutating func run() throws {
        var previous = context.cutoff
        var stoppedEarly = false
        for date in timelineDates {
            if try totalBalances().allSatisfy(\.isZero), !hasFutureSettlement(after: previous) {
                break
            }
            try accrue(to: date)
            let acceptedCash = try applyAcceptedSettlements(on: date)
            guard requestDates.contains(date) else { previous = date; continue }
            let minima = try activeMinima(date)
            guard let budget = request.budgets[date] else {
                gaps.append("missing payoff budget"); stoppedEarly = true; break
            }
            try budget.require(currency: context.reportingCurrency)
            try PlanningValidation.nonnegative(budget)
            let needed = try minima.reduce(ExactRational.zero) { try $0.adding($1) }
            var available = CapitalArithmetic.positive(try ExactRational(budget.amount).subtracting(acceptedCash))
            guard try available.compared(to: needed) != .orderedAscending else {
                gaps.append("infeasible minimum payments"); stoppedEarly = true; break
            }
            for index in request.loans.indices {
                available = try available.subtracting(pay(index, date: date, amount: minima[index]))
            }
            for index in try ordered(date: date) {
                guard !request.loans[index].pauses.contains(where: { $0.contains(date) }) else { continue }
                available = try available.subtracting(pay(index, date: date, amount: available))
            }
            try recordAmortization(on: date)
            previous = date

        }
        if !stoppedEarly, try totalBalances().contains(where: { !$0.isZero }) {
            gaps.append("payoff horizon exhausted")
        }
    }

    private mutating func recordAmortization(on date: FinancialDate) throws {
        for index in balances.indices {
            let value = try balances[index].adding(interests[index])
            let grown = try value.adding(acceptedReduction[index]).compared(to: amortizationSnapshot[index])
            if grown == .orderedDescending {
                negative.insert(reference(request.loans[index]))
                if !request.loans[index].pauses.contains(where: { $0.contains(date) }) {
                    shortfall.insert(reference(request.loans[index]))
                }
            }
            amortizationSnapshot[index] = value
            acceptedReduction[index] = .zero
        }
    }

    func outcome() throws -> DebtPayoffOutcome {
        var remaining: [ScopedReference<Debt>: Money] = [:]
        var exact: [ScopedReference<Debt>: ExactQuantity] = [:]
        for index in balances.indices {
            exact[reference(request.loans[index])] = ExactQuantity(
                value: try total(index), unit: .money(currency(index)))
            remaining[reference(request.loans[index])] = try CapitalArithmetic.money(
                total(index), currency: currency(index))
        }
        var creditValues: [ScopedReference<Debt>: ExactQuantity] = [:]
        for index in credits.indices {
            creditValues[reference(request.loans[index])] = ExactQuantity(
                value: credits[index], unit: .money(currency(index)))
        }
        return DebtPayoffOutcome(
            request: request, payments: payments, remaining: remaining, remainingExact: exact, credits: creditValues,
            completed: exact.values.allSatisfy { $0.value.isZero }, negativeAmortization: negative,
            paymentShortfall: shortfall)
    }

    private func reference(_ loan: DebtPayoffLoan) -> ScopedReference<Debt> {
        ScopedReference(spaceID: context.basis.spaceID, id: loan.input.debt.id)
    }
    func currency(_ index: Int) -> Currency { request.loans[index].minimum.currency }
    func total(_ index: Int) throws -> ExactRational {
        try balances[index].adding(interests[index]).adding(fees[index])
    }
    private func totalBalances() throws -> [ExactRational] { try balances.indices.map { try total($0) } }

    private func activeMinima(_ date: FinancialDate) throws -> [ExactRational] {
        try request.loans.indices.map { index in
            if request.loans[index].pauses.contains(where: { $0.contains(date) }) { return .zero }
            let posted = try CapitalArithmetic.money(interests[index], currency: currency(index))
            let owed = try balances[index].adding(ExactRational(posted.amount)).adding(fees[index])
            let cap = owed.isZero ? try total(index) : owed
            return try CapitalArithmetic.minimum(ExactRational(request.loans[index].minimum.amount), cap)
                .multiplied(by: reportingMultipliers[index])
        }
    }
}
