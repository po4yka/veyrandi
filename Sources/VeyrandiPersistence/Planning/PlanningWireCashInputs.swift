import Foundation
import VeyrandiApplication
import VeyrandiCore

struct PlanningWireCashSource: Codable {
    let plan: LedgerWireBudget
    let target: LedgerWireFundingTarget
    let category: LedgerWireCategory
    init(_ value: NativeCashBudgetSource) {
        plan = .init(value.plan); target = .init(value.target); category = .init(value.category)
    }
    func value() throws -> NativeCashBudgetSource {
        try .init(plan: plan.value(), target: target.value(), category: category.value())
    }
}
enum PlanningWireCashOriginal: Codable {
    case fresh, editing(PlanningWireCashSource)
    init(_ value: NativeCashBudgetSource?) { self = value.map { .editing(.init($0)) } ?? .fresh }
    func value() throws -> NativeCashBudgetSource? {
        switch self {
        case .fresh: nil
        case .editing(let value): try value.value()
        }
    }
}
enum PlanningWireCashCategory: Codable {
    case undecided, existing(LedgerWireCategory), named(String)
    init(_ value: NativeCashBudgetCategory?) {
        switch value {
        case nil: self = .undecided
        case .existing(let value): self = .existing(.init(value))
        case .named(let value): self = .named(value)
        }
    }
    func value() throws -> NativeCashBudgetCategory? {
        switch self {
        case .undecided: nil
        case .existing(let value): try .existing(value.value())
        case .named(let name): .named(name)
        }
    }
}
struct PlanningWireCashInput: Codable {
    let space: UUID, budget: UUID, target: UUID, category: UUID, rule: UUID, operation: UUID
    let original: PlanningWireCashOriginal
    let name: String
    let currency: PlanningWireCurrency
    let selection: PlanningWireCashCategory
    let anchor: LedgerWireDay, horizon: LedgerWireDay
    let cycle: LedgerWireBudgetCycle
    init(_ value: NativeCashBudgetInput) {
        space = value.spaceID.rawValue; budget = value.budgetID.rawValue; target = value.targetID.rawValue
        category = value.categoryID.rawValue; rule = value.ruleID.rawValue; operation = value.operationID
        original = .init(value.original); name = value.name; currency = .init(value.currency)
        selection = .init(value.category); anchor = .init(value.anchor); horizon = .init(value.horizonEnd)
        cycle = .init(value.cycle)
    }
    func value() throws -> NativeCashBudgetInput {
        try .init(
            restoringBudgetID: .init(budget), targetID: .init(target), categoryID: .init(category),
            ruleID: .init(rule), operationID: operation, spaceID: .init(space), original: original.value(),
            name: name, currency: currency.value(), category: selection.value(), anchor: anchor.value(),
            horizonEnd: horizon.value(), cycle: cycle.value())
    }
}
