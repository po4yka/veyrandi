import Foundation
import VeyrandiApplication
import VeyrandiCore

enum PlanningWireCurrency: Codable {
    case unassigned, selected(String)
    init(_ value: Currency?) { self = value.map { .selected($0.code) } ?? .unassigned }
    func value() throws -> Currency? {
        switch self {
        case .unassigned: nil
        case .selected(let code): try Currency(code: code)
        }
    }
}
enum PlanningWireBudgetOriginal: Codable {
    case fresh, editing(LedgerWireBudget)
    init(_ value: BudgetPlan?) { self = value.map { .editing(.init($0)) } ?? .fresh }
    func value() throws -> BudgetPlan? {
        switch self {
        case .fresh: nil
        case .editing(let value): try value.value()
        }
    }
}
struct PlanningWireBudgetInput: Codable {
    let space: UUID, budget: UUID, operation: UUID
    let original: PlanningWireBudgetOriginal
    let name: String
    let currency: PlanningWireCurrency
    let anchor: LedgerWireDay, horizon: LedgerWireDay
    let cycle: LedgerWireBudgetCycle
    let rollover: String
    let envelopes: [PlanningWireEnvelope]
    init(_ value: NativeBudgetInput) {
        space = value.spaceID.rawValue; budget = value.budgetID.rawValue; operation = value.operationID
        original = .init(value.original); name = value.name; currency = .init(value.currency)
        anchor = .init(value.anchor); horizon = .init(value.horizonEnd); cycle = .init(value.cycle)
        rollover = value.rollover.rawValue
        envelopes = value.envelopes.map {
            .init(rule: $0.ruleID.rawValue, category: $0.categoryID.rawValue, newCategory: $0.newCategoryName)
        }
    }
    func value() throws -> NativeBudgetInput {
        guard let rollover = RolloverMode(rawValue: rollover) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            restoringBudgetID: .init(budget), operationID: operation, spaceID: .init(space),
            original: original.value(), name: name, currency: currency.value(), anchor: anchor.value(),
            horizonEnd: horizon.value(), cycle: cycle.value(), rollover: rollover,
            envelopes: envelopes.map {
                .init(ruleID: .init($0.rule), categoryID: .init($0.category), newCategoryName: $0.newCategory)
            })
    }
}
struct PlanningWireEnvelope: Codable {
    let rule: UUID, category: UUID
    let newCategory: String?
}
struct PlanningWireEnvelopeText: Codable {
    let rule: UUID, text: String
    static func value(_ values: [Self]) throws -> [EntityID<BudgetRule>: String] {
        guard Set(values.map(\.rule)).count == values.count else { throw LedgerPersistenceError.invalidArchive }
        return Dictionary(uniqueKeysWithValues: values.map { (EntityID<BudgetRule>($0.rule), $0.text) })
    }
}
struct PlanningWireGoalSource: Codable {
    let goal: LedgerWireGoal
    let target: LedgerWireFundingTarget
    init(_ value: NativeGoalSource) { goal = .init(value.goal); target = .init(value.target) }
    func value() throws -> NativeGoalSource { try .init(goal: goal.value(), target: target.value()) }
}
enum PlanningWireGoalOriginal: Codable {
    case fresh, editing(PlanningWireGoalSource)
    init(_ value: NativeGoalSource?) { self = value.map { .editing(.init($0)) } ?? .fresh }
    func value() throws -> NativeGoalSource? {
        switch self {
        case .fresh: nil
        case .editing(let value): try value.value()
        }
    }
}
enum PlanningWireOptionalDay: Codable {
    case absent, selected(LedgerWireDay)
    init(_ value: FinancialDate?) { self = value.map { .selected(.init($0)) } ?? .absent }
    func value() throws -> FinancialDate? {
        switch self {
        case .absent: nil
        case .selected(let value): try value.value()
        }
    }
}
struct PlanningWireGoalInput: Codable {
    let space: UUID, goal: UUID, target: UUID, operation: UUID
    let original: PlanningWireGoalOriginal
    let name: String
    let currency: PlanningWireCurrency
    let deadline: PlanningWireOptionalDay
    let account: UUID?
    let minimumReserve: LedgerWireMoney?
    let monthlyContribution: LedgerWireMoney?
    init(_ value: NativeGoalInput) {
        space = value.spaceID.rawValue; goal = value.goalID.rawValue; target = value.targetID.rawValue
        operation = value.operationID; original = .init(value.original); name = value.name
        currency = .init(value.currency); deadline = .init(value.deadline); account = value.account?.rawValue
        minimumReserve = value.minimumReserve.map(LedgerWireMoney.init)
        monthlyContribution = value.monthlyContribution.map(LedgerWireMoney.init)
    }
    func value() throws -> NativeGoalInput {
        try .init(
            restoringGoalID: .init(goal), targetID: .init(target), operationID: operation,
            spaceID: .init(space), original: original.value(), name: name, currency: currency.value(),
            deadline: deadline.value(), account: account.map { .init($0) }, minimumReserve: minimumReserve?.value(),
            monthlyContribution: monthlyContribution?.value())
    }
}
