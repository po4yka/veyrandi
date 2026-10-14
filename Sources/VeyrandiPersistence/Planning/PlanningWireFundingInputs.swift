import Foundation
import VeyrandiApplication
import VeyrandiCore

enum PlanningWireFundingSource: Codable {
    case undecided, selected(LedgerWireFundingSource)
    init(_ value: FundingSource?) { self = value.map { .selected(.init($0)) } ?? .undecided }
    var value: FundingSource? {
        switch self {
        case .undecided: nil
        case .selected(let value): value.value()
        }
    }
}
struct PlanningWireGoalAssignment: Codable {
    let goal: PlanningWireGoalSource
    let allocation: UUID, operation: UUID
    let cutoff: LedgerWireDay
    let timeZone: String
    let source: PlanningWireFundingSource
    init(_ value: NativeGoalAssignmentInput) {
        goal = .init(value.goal); allocation = value.allocationID.rawValue; operation = value.operationID
        cutoff = .init(value.cutoff); timeZone = value.timeZoneIdentifier; source = .init(value.source)
    }
    func value() throws -> NativeGoalAssignmentInput {
        try .init(
            restoringAllocationID: .init(allocation), operationID: operation, goal: goal.value(),
            cutoff: cutoff.value(), timeZoneIdentifier: timeZone, source: source.value)
    }
}
struct PlanningWireCashAssignment: Codable {
    let budget: PlanningWireCashSource
    let period: LedgerWireBudgetPeriod
    let allocation: UUID, operation: UUID
    let cutoff: LedgerWireDay
    let timeZone: String
    let source: PlanningWireFundingSource
    init(_ value: NativeCashBudgetAssignmentInput) {
        budget = .init(value.budget); period = .init(value.period)
        allocation = value.allocationID.rawValue; operation = value.operationID
        cutoff = .init(value.cutoff); timeZone = value.timeZoneIdentifier; source = .init(value.source)
    }
    func value() throws -> NativeCashBudgetAssignmentInput {
        let owner = try budget.value()
        return try .init(
            restoringAllocationID: .init(allocation), operationID: operation, budget: owner,
            period: period.value(schedule: owner.plan.schedule), cutoff: cutoff.value(), timeZoneIdentifier: timeZone,
            source: source.value)
    }
}
enum PlanningWireUseChoice: Codable {
    case undecided, consumed(LedgerWireEvent, UUID), released(Bool)
    init(_ value: NativeCashBudgetUseChoice?) {
        switch value {
        case nil: self = .undecided
        case .consumed(let event, let component): self = .consumed(.init(event), component.rawValue)
        case .released(let confirmed): self = .released(confirmed)
        }
    }
    func value(units: [UUID: AccountUnit]) throws -> NativeCashBudgetUseChoice? {
        switch self {
        case .undecided: nil
        case .consumed(let event, let component):
            try .consumed(event: event.value(units: units), component: .init(component))
        case .released(let confirmed): .released(confirmedProtectedRelease: confirmed)
        }
    }
}
struct PlanningWireCashUse: Codable {
    let budget: PlanningWireCashSource
    let period: LedgerWireBudgetPeriod
    let allocation: LedgerWireFundingAllocation
    let use: UUID, operation: UUID
    let cutoff: LedgerWireDay
    let timeZone: String
    let choice: PlanningWireUseChoice
    init(_ value: NativeCashBudgetUseInput) {
        budget = .init(value.budget); period = .init(value.period); allocation = .init(value.allocation)
        use = value.useID.rawValue; operation = value.operationID; cutoff = .init(value.cutoff)
        timeZone = value.timeZoneIdentifier; choice = .init(value.choice)
    }
    func value(units: [UUID: AccountUnit]) throws -> NativeCashBudgetUseInput {
        let owner = try budget.value()
        return try .init(
            restoringUseID: .init(use), operationID: operation, budget: owner,
            period: period.value(schedule: owner.plan.schedule), allocation: allocation.value(),
            cutoff: cutoff.value(), timeZoneIdentifier: timeZone, choice: choice.value(units: units))
    }
}
