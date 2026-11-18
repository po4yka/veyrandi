import VeyrandiCore

struct LedgerWireDebtRepayment: Codable {
    let minimum: LedgerWireMoney?
    let priority: Int
    let pauseStart: LedgerWireDay?
    let pauseEnd: LedgerWireDay?
    init(_ value: DebtRepaymentTerms) {
        minimum = value.minimum.map(LedgerWireMoney.init); priority = value.priority
        pauseStart = value.pause.map { .init($0.start) }; pauseEnd = value.pause.map { .init($0.end) }
    }
    func value() throws -> DebtRepaymentTerms {
        let pause: FinancialDateRange?
        switch (pauseStart, pauseEnd) {
        case (nil, nil): pause = nil
        case (let start?, let end?): pause = try .init(start: start.value(), end: end.value())
        default: throw LedgerPersistenceError.invalidArchive
        }
        return try .init(minimum: minimum?.value(), priority: priority, pause: pause)
    }
}

struct LedgerWireDebtPayoff: Codable {
    struct Row: Codable {
        let date: LedgerWireDay
        let debt: LedgerWireReference
        let principal: LedgerWireMoney
        let interest: LedgerWireMoney
        let fees: LedgerWireMoney
        let total: LedgerWireMoney
        init(_ value: RetainedDebtPayoffRow) {
            date = .init(value.date); debt = .init(value.debt); principal = .init(value.principal)
            interest = .init(value.interest); fees = .init(value.fees); total = .init(value.total)
        }
        func value() throws -> RetainedDebtPayoffRow {
            try .init(
                date: date.value(), debt: debt.value(), principal: principal.value(), interest: interest.value(),
                fees: fees.value(), total: total.value())
        }
    }
    let strategy: String
    let budget: LedgerWireMoney
    let start: LedgerWireDay
    let horizonMonths: Int
    let rows: [Row]
    let remaining: LedgerWireMoney
    let interest: LedgerWireMoney
    let completed: Bool
    let sourceDigest: String
    init(_ value: RetainedDebtPayoff) {
        strategy = value.strategy.rawValue; budget = .init(value.budget); start = .init(value.start)
        horizonMonths = value.horizonMonths; rows = value.rows.map(Row.init); remaining = .init(value.remaining)
        interest = .init(value.interest)
        completed = value.completed; sourceDigest = value.sourceDigest
    }
    func value() throws -> RetainedDebtPayoff {
        guard let strategy = RetainedDebtPayoffStrategy(rawValue: strategy) else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            strategy: strategy, budget: budget.value(), start: start.value(), horizonMonths: horizonMonths,
            rows: rows.map { try $0.value() }, remaining: remaining.value(), interest: interest.value(),
            completed: completed,
            sourceDigest: sourceDigest)
    }
}
