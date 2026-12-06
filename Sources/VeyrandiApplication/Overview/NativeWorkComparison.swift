public import VeyrandiCore

public enum NativeWorkGap: Error, Hashable, Sendable {
    case cost, unavailableCost, refunded, job
    case shifts(EntityID<Job>), terms(EntityID<Job>), referenceHours(EntityID<Job>), rate(EntityID<Job>)

    public var job: EntityID<Job>? {
        switch self {
        case .cost, .unavailableCost, .refunded, .job: nil
        case .shifts(let id), .terms(let id), .referenceHours(let id), .rate(let id): id
        }
    }
}

public struct NativeWorkBasis: Hashable, Sendable {
    public let job: EntityID<Job>?
    public let name: String
    public let earnings: Money
    public let hours: ExactRational
    public let share: ExactRational

    public func perHour() throws -> ExactRational {
        try ExactRational(earnings.amount).multiplied(by: share).divided(by: hours)
    }

    public var shownPerHour: (money: Money, isRounded: Bool)? {
        do {
            let exact = try perHour()
            guard let shown = try MoneyTimeRate(perHour: exact, currency: earnings.currency).shownMoney(forHours: .one)
            else { return nil }
            return (shown, ExactRational(shown.amount) != exact)
        } catch {
            NativeFailureLog.record("work comparison rate", error)
            return nil
        }
    }
}

public struct NativeWorkResult: Hashable, Sendable {
    public let workHours: ExactRational
    public let incomePeriods: ExactRational?
}

public struct NativeWorkResolved: Hashable, Sendable {
    public let name: String
    public let cost: Money
    public let inputs: NativeOverviewWorkInsight
    public let bases: [NativeWorkBasis]
    public let paidHours: ExactRational?

    public var pay: NativeWorkPayBasis {
        if case .jobs(_, let pay, _) = inputs.earnings { pay } else { .net }
    }

    public var isStated: Bool {
        if case .jobs(_, _, .terms) = inputs.earnings { true } else { false }
    }

    public func calculate(
        read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis] = []
    ) throws -> NativeWorkResult? {
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: cutoff, reportingCurrency: cost.currency, rates: rates)
        guard isStated else {
            let result = try FinancialEquivalentEngine.earning(
                context: context, current: read.basis, cost: cost,
                earnings: try bases.map {
                    try .init(period: inputs.period, netIncome: $0.earnings, matchedHours: $0.hours)
                })
            guard let value = result.value, let hours = value.workHours else { return nil }
            return .init(workHours: hours, incomePeriods: value.incomePeriods)
        }
        var total = ExactRational.zero
        for basis in bases {
            guard let pay = try context.converted(basis.earnings, to: cost.currency) else { return nil }
            total = try total.adding(pay.value.multiplied(by: basis.share).divided(by: basis.hours))
        }
        let mean = try total.divided(by: ExactRational(ExactDecimal(integer: Int64(bases.count))))
        return .init(workHours: try ExactRational(cost.amount).divided(by: mean), incomePeriods: nil)
    }
}

public enum NativeWorkComparison {
    public static func defaultCost(_ plans: [NativePlan]) -> NativePlan? {
        plans.first { !$0.archived && $0.kind == .purchase && $0.estimate.map { $0.isPositive } == true }
    }

    public static func inputs(
        saved: NativeOverviewWorkInsight?, plans: [NativePlan], jobs: [NativeJob], today: FinancialDate
    ) -> NativeOverviewWorkInsight? {
        if let saved { return saved }
        do {
            return try NativeOverviewWorkInsight(
                cost: defaultCost(plans).map { .plan($0.id) },
                earnings: .jobs(Array(jobs.filter { !$0.archived }.map(\.id).prefix(32)), pay: .net, hours: .terms),
                period: .init(start: today, end: today))
        } catch {
            NativeFailureLog.record("work comparison defaults", error)
            return nil
        }
    }

    public static func records(
        _ candidates: [EntityID<LedgerEvent>], in book: LedgerBook
    ) -> [LedgerEvent] {
        var seen = Set<EntityID<LedgerEvent>>()
        return candidates.compactMap { id in
            guard seen.insert(id).inserted else { return nil }
            return purchase(id, in: book)
        }
    }

    public static func resolve(
        _ inputs: NativeOverviewWorkInsight, jobs: [NativeJob], plans: [NativePlan], book: LedgerBook?,
        read: FinancialEngineRead
    ) throws -> Result<NativeWorkResolved, NativeWorkGap> {
        let cost: (name: String, amount: Money)
        switch try self.cost(inputs.cost, plans: plans, book: book) {
        case .success(let value): cost = value
        case .failure(let gap): return .failure(gap)
        }
        let bases: [NativeWorkBasis]
        switch try earnings(inputs, jobs: jobs, read: read) {
        case .success(let value): bases = value
        case .failure(let gap): return .failure(gap)
        }
        let hours: ExactRational? =
            if case .jobs(_, _, .terms) = inputs.earnings {
                nil
            } else {
                try bases.reduce(ExactRational.zero) { try $0.adding($1.hours) }
            }
        return .success(.init(name: cost.name, cost: cost.amount, inputs: inputs, bases: bases, paidHours: hours))
    }

    private static func cost(
        _ cost: NativeWorkCost?, plans: [NativePlan], book: LedgerBook?
    ) throws -> Result<(name: String, amount: Money), NativeWorkGap> {
        switch cost {
        case nil: return .failure(.cost)
        case .price(let name, let amount): return .success((name, amount))
        case .plan(let id):
            guard let plan = plans.first(where: { $0.id == id && !$0.archived }),
                let estimate = plan.estimate, estimate.isPositive
            else { return .failure(.unavailableCost) }
            return .success((plan.name, estimate))
        case .record(let id):
            guard let book, let event = purchase(id, in: book),
                let left = try NativePurchaseRefund.remaining(of: event, in: book)
            else { return .failure(.unavailableCost) }
            guard left.isPositive else { return .failure(.refunded) }
            return .success((NativeSourceRecords.title(of: event, in: book), left))
        }
    }

    private static func earnings(
        _ inputs: NativeOverviewWorkInsight, jobs: [NativeJob], read: FinancialEngineRead
    ) throws -> Result<[NativeWorkBasis], NativeWorkGap> {
        switch inputs.earnings {
        case .entered(let pay, let hours):
            return .success([.init(job: nil, name: "", earnings: pay, hours: ExactRational(hours), share: .one)])
        case .jobs(let ids, let pay, let source):
            let chosen = ids.compactMap { id in jobs.first { $0.id == id && !$0.archived } }
            guard !chosen.isEmpty else { return .failure(.job) }
            var found: [NativeWorkBasis] = []
            for job in chosen {
                let basis =
                    switch source {
                    case .shifts: try observed(job, pay: pay, period: inputs.period, read: read)
                    case .terms: try stated(job, pay: pay, on: inputs.period.end)
                    }
                switch basis {
                case .success(let value): found.append(value)
                case .failure(let gap): return .failure(gap)
                }
            }
            return .success(found)
        }
    }

    private static func purchase(_ id: EntityID<LedgerEvent>, in book: LedgerBook) -> LedgerEvent? {
        book.events.first {
            $0.id == id && $0.metadata.state.hasFinancialEffect && $0.components.contains { $0.purpose == .expense }
        }
    }

    private static func observed(
        _ job: NativeJob, pay: NativeWorkPayBasis, period: FinancialDateRange, read: FinancialEngineRead
    ) throws -> Result<NativeWorkBasis, NativeWorkGap> {
        var scoped = job
        scoped.shifts = job.shifts.filter { $0.removedAt == nil && period.contains($0.details.day) }
        guard !scoped.shifts.isEmpty else { return .failure(.shifts(job.id)) }
        guard scoped.shifts.allSatisfy({ job.terms(on: $0.details.day) != nil }) else {
            return .failure(.terms(job.id))
        }
        let summary = try NativeWorkRecords.summary(scoped, read: read, cutoff: period.end)
        guard summary.paidHours.isPositive else { return .failure(.shifts(job.id)) }
        let earnings = pay == .net ? summary.net : summary.gross
        guard earnings.isPositive else { return .failure(.rate(job.id)) }
        return .success(
            .init(job: job.id, name: job.name, earnings: earnings, hours: summary.paidHours, share: .one))
    }

    private static func stated(
        _ job: NativeJob, pay: NativeWorkPayBasis, on day: FinancialDate
    ) throws -> Result<NativeWorkBasis, NativeWorkGap> {
        guard let terms = job.terms(on: day) else { return .failure(.terms(job.id)) }
        let gross: Money
        let hours: ExactRational
        switch terms.definition.basis {
        case .hourly(let money):
            gross = money
            hours = .one
        case .fixed(let money), .piece(let money, _):
            guard let reference = terms.referenceHours, reference.isPositive else {
                return .failure(.referenceHours(job.id))
            }
            gross = money
            hours = ExactRational(reference)
        }
        let share =
            pay == .gross
            ? ExactRational.one
            : try ExactRational.one.subtracting(ExactRational(terms.definition.adjustments.userDeductionRate))
        guard gross.isPositive, share.isPositive else { return .failure(.rate(job.id)) }
        return .success(.init(job: job.id, name: job.name, earnings: gross, hours: hours, share: share))
    }
}
