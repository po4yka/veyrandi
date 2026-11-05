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
    let fundingRule: PlanningWireCashRule
    init(_ value: NativeCashBudgetInput) {
        space = value.spaceID.rawValue; budget = value.budgetID.rawValue; target = value.targetID.rawValue
        category = value.categoryID.rawValue; rule = value.ruleID.rawValue; operation = value.operationID
        original = .init(value.original); name = value.name; currency = .init(value.currency)
        selection = .init(value.category); anchor = .init(value.anchor); horizon = .init(value.horizonEnd)
        cycle = .init(value.cycle); fundingRule = .init(value.rule)
    }
    func value() throws -> NativeCashBudgetInput {
        try .init(
            restoringBudgetID: .init(budget), targetID: .init(target), categoryID: .init(category),
            ruleID: .init(rule), operationID: operation, spaceID: .init(space), original: original.value(),
            name: name, currency: currency.value(), category: selection.value(), anchor: anchor.value(),
            horizonEnd: horizon.value(), cycle: cycle.value(), rule: fundingRule.value())
    }
}
struct PlanningWireCashRule: Codable {
    let kind: String
    let target: LedgerWireMoney?, contribution: LedgerWireMoney?, minimum: LedgerWireMoney?
    let every: Int, priority: Int
    let due: LedgerWireDay?
    let protected: Bool
    let targetText: String, contributionText: String, minimumText: String
    init(_ value: NativeCashBudgetRule) {
        kind = value.kind.rawValue; target = value.target.map { .init($0) }
        contribution = value.contribution.map { .init($0) }; minimum = value.minimumReserve.map { .init($0) }
        every = value.everyCycles; priority = value.priority; due = value.dueDate.map { .init($0) }
        protected = value.protected; targetText = value.targetText
        contributionText = value.contributionText; minimumText = value.minimumText
    }
    func value() throws -> NativeCashBudgetRule {
        guard let kind = NativeCashBudgetRule.Kind(rawValue: kind) else { throw LedgerPersistenceError.invalidArchive }
        var rule = NativeCashBudgetRule()
        rule.kind = kind; rule.target = try target?.value(); rule.contribution = try contribution?.value()
        rule.minimumReserve = try minimum?.value(); rule.everyCycles = every; rule.priority = priority
        rule.dueDate = try due?.value(); rule.protected = protected; rule.targetText = targetText
        rule.contributionText = contributionText; rule.minimumText = minimumText
        return rule
    }
}
