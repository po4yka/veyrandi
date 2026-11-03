import Foundation
import VeyrandiCore

enum LedgerWireBudgetCycle: Codable {
    case days(Int), weeks(Int), months(Int), years(Int)
    init(_ value: BudgetCycle) {
        switch value {
        case .days(let count): self = .days(count)
        case .weeks(let count): self = .weeks(count)
        case .months(let count): self = .months(count)
        case .years(let count): self = .years(count)
        }
    }
    func value() -> BudgetCycle {
        switch self {
        case .days(let count): .days(count)
        case .weeks(let count): .weeks(count)
        case .months(let count): .months(count)
        case .years(let count): .years(count)
        }
    }
}

struct LedgerWireBudgetSchedule: Codable {
    let anchor: LedgerWireDay
    let cycle: LedgerWireBudgetCycle
    let start: LedgerWireDay
    let end: LedgerWireDay
    let limit: LedgerWireMoney?
    let rollover: String
    let cap: LedgerWireMoney?
    let rolloverRevision: UInt64
    init(_ value: BudgetSchedule) {
        anchor = .init(value.anchor); cycle = .init(value.cycle)
        start = .init(value.horizon.start); end = .init(value.horizon.end)
        limit = value.limit.map(LedgerWireMoney.init); rollover = value.rollover.mode.rawValue
        cap = value.rollover.cap.map(LedgerWireMoney.init); rolloverRevision = value.rollover.revision.rawValue
    }
    func value() throws -> BudgetSchedule {
        guard let mode = RolloverMode(rawValue: rollover) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            anchor: anchor.value(), cycle: cycle.value(), horizon: .init(start: start.value(), end: end.value()),
            limit: limit?.value(),
            rollover: .init(mode: mode, cap: cap?.value(), revision: .init(rolloverRevision)))
    }
}

struct LedgerWireBudgetPeriod: Codable {
    let id: String
    let metadata: LedgerWireMetadata
    let budget: LedgerWireReference
    let start: LedgerWireDay
    let end: LedgerWireDay
    let closed: LedgerWireReference?
    init(_ value: BudgetPeriod) {
        id = value.id.rawValue.uuidString; metadata = .init(value.metadata); budget = .init(value.budget)
        start = .init(value.definition.dates.start); end = .init(value.definition.dates.end)
        closed = value.definition.closedSnapshot.map(LedgerWireReference.init)
    }
    func value(schedule: BudgetSchedule) throws -> BudgetPeriod {
        guard let identity = UUID(uuidString: id) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(identity), metadata: metadata.value(), budget: budget.value(),
            definition: .init(
                dates: .init(start: start.value(), end: end.value()), limit: schedule.limit,
                rollover: schedule.rollover, closedSnapshot: closed?.value()))
    }
}

struct LedgerWireBudgetRule: Codable {
    let id: String
    let metadata: LedgerWireMetadata
    let budget: LedgerWireReference
    let rank: Int
    let categories: [LedgerWireReference]
    let tags: [LedgerWireReference]
    let accounts: [LedgerWireReference]
    let contexts: [LedgerWireReference]
    let excluded: Bool
    let limit: LedgerWireMoney?
    init(_ value: BudgetRule) {
        id = value.id.rawValue.uuidString; metadata = .init(value.metadata); budget = .init(value.budget)
        rank = value.rank; excluded = value.selection.excluded; limit = value.limit.map(LedgerWireMoney.init)
        categories = value.selection.categories.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }.map(
            LedgerWireReference.init)
        tags = value.selection.tags.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }.map(
            LedgerWireReference.init)
        accounts = value.selection.accounts.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }.map(
            LedgerWireReference.init)
        contexts = value.selection.contexts.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }.map(
            LedgerWireReference.init)
    }
    func value() throws -> BudgetRule {
        guard let identity = UUID(uuidString: id) else { throw LedgerPersistenceError.invalidArchive }
        let categories: [ScopedReference<VeyrandiCore.Category>] = categories.map { $0.value() }
        let tags: [ScopedReference<Tag>] = tags.map { $0.value() }
        let accounts: [ScopedReference<Account>] = accounts.map { $0.value() }
        let contexts: [ScopedReference<Context>] = contexts.map { $0.value() }
        guard Set(categories).count == categories.count, Set(tags).count == tags.count,
            Set(accounts).count == accounts.count, Set(contexts).count == contexts.count
        else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(identity), metadata: metadata.value(), budget: budget.value(), rank: rank,
            selection: .init(
                categories: Set(categories), tags: Set(tags), accounts: Set(accounts), contexts: Set(contexts),
                excluded: excluded), limit: limit?.value())
    }
}

struct LedgerWireBudgetLimitMove: Codable {
    let id: String
    let metadata: LedgerWireMetadata
    let budget: LedgerWireReference
    let period: String
    let source: String
    let destination: String
    let money: LedgerWireMoney
    init(_ value: BudgetLimitMove) {
        id = value.id.rawValue.uuidString; metadata = .init(value.metadata); budget = .init(value.budget)
        period = value.period.rawValue.uuidString; source = value.source.rawValue.uuidString
        destination = value.destination.rawValue.uuidString; money = .init(value.money)
    }
    func value() throws -> BudgetLimitMove {
        guard let identity = UUID(uuidString: id), let period = UUID(uuidString: period),
            let source = UUID(uuidString: source), let destination = UUID(uuidString: destination)
        else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(identity), metadata: metadata.value(), budget: budget.value(), period: .init(period),
            source: .init(source), destination: .init(destination), money: money.value())
    }
}

enum LedgerWireBudgetFunding: Codable {
    case expenseLimit
    case cash(LedgerWireReference)
    init(_ value: BudgetPlan) {
        if let target = value.fundingTarget { self = .cash(.init(target)) } else { self = .expenseLimit }
    }
    var reference: ScopedReference<FundingTarget>? {
        switch self {
        case .expenseLimit: nil

        case .cash(let value): value.value()
        }
    }
}

struct LedgerWireBudget: Codable {
    let id: String
    let metadata: LedgerWireMetadata
    let name: String
    let mode: String
    let currency: String
    let schedule: LedgerWireBudgetSchedule
    let periods: [LedgerWireBudgetPeriod]
    let rules: [LedgerWireBudgetRule]
    let limitMoves: [LedgerWireBudgetLimitMove]
    let funding: LedgerWireBudgetFunding
    init(_ value: BudgetPlan) {
        id = value.budget.id.rawValue.uuidString; metadata = .init(value.budget.metadata)
        name = value.budget.definition.name; mode = value.budget.definition.mode.rawValue
        currency = value.budget.definition.currency.code; schedule = .init(value.schedule)
        periods = value.periods.map(LedgerWireBudgetPeriod.init); rules = value.rules.map(LedgerWireBudgetRule.init)
        limitMoves = value.limitMoves.map(LedgerWireBudgetLimitMove.init); funding = .init(value)
    }
    func value() throws -> BudgetPlan {
        guard let identity = UUID(uuidString: id), let mode = BudgetMode(rawValue: mode) else {
            throw LedgerPersistenceError.invalidArchive
        }
        let schedule = try schedule.value()
        let budget = try Budget(
            id: .init(identity), metadata: metadata.value(),
            definition: .init(name: name, mode: mode, currency: Currency(code: currency)))
        return try .init(
            budget: budget, schedule: schedule, periods: periods.map { try $0.value(schedule: schedule) },
            rules: rules.map { try $0.value() }, fundingTarget: funding.reference,
            limitMoves: limitMoves.map { try $0.value() })
    }
}
