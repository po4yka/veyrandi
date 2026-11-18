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
    let protected: Bool
    let period: LedgerWireDateRange?
    let transferFrom: UUID?
    let transferEvent: UUID
    let transferComponent: UUID
    init(_ value: NativeGoalAssignmentInput) {
        goal = .init(value.goal); allocation = value.allocationID.rawValue; operation = value.operationID
        cutoff = .init(value.cutoff); timeZone = value.timeZoneIdentifier; source = .init(value.source)
        protected = value.protected; period = value.period.map(LedgerWireDateRange.init)
        transferFrom = value.transferFrom?.rawValue; transferEvent = value.transferEventID.rawValue
        transferComponent = value.transferComponentID.rawValue
    }
    func value() throws -> NativeGoalAssignmentInput {
        try .init(
            restoringAllocationID: .init(allocation), operationID: operation, goal: goal.value(),
            cutoff: cutoff.value(), timeZoneIdentifier: timeZone, source: source.value, protected: protected,
            period: period?.value(), transferFrom: transferFrom.map { .init($0) },
            transferEventID: .init(transferEvent), transferComponentID: .init(transferComponent))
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
struct PlanningWireCashProposalLine: Codable {
    let budget: PlanningWireCashSource
    let period: LedgerWireBudgetPeriod
    let allocation: UUID
    let requested: LedgerWireMoney
    init(_ value: NativeCashBudgetProposalLine) {
        budget = .init(value.source); period = .init(value.period)
        allocation = value.allocationID.rawValue; requested = .init(value.requested)
    }
    func value() throws -> NativeCashBudgetProposalLine {
        let owner = try budget.value()
        return try .init(
            source: owner, period: period.value(schedule: owner.plan.schedule), allocationID: .init(allocation),
            requested: requested.value())
    }
}
struct PlanningWireCashProposal: Codable {
    let space: UUID, operation: UUID
    let currency: String
    let cutoff: LedgerWireDay
    let timeZone: String
    let lines: [PlanningWireCashProposalLine]
    let selected: [UUID]
    let partial: Bool
    init(_ value: NativeCashBudgetProposalInput) {
        space = value.spaceID.rawValue; operation = value.operationID; currency = value.currency.code
        cutoff = .init(value.cutoff); timeZone = value.timeZoneIdentifier
        lines = value.lines.map(PlanningWireCashProposalLine.init)
        selected = value.selected.map(\.rawValue).sorted { $0.uuidString < $1.uuidString }
        partial = value.allowPartial
    }
    func value() throws -> NativeCashBudgetProposalInput {
        try .init(
            restoringOperationID: operation, spaceID: .init(space), currency: Currency(code: currency),
            cutoff: cutoff.value(), timeZoneIdentifier: timeZone, lines: lines.map { try $0.value() },
            selected: Set(selected.map { EntityID<Budget>($0) }), allowPartial: partial)
    }
}
struct PlanningWireCashMove: Codable {
    let budget: PlanningWireCashSource
    let period: LedgerWireBudgetPeriod
    let allocation: LedgerWireFundingAllocation
    let use: UUID, destinationAllocation: UUID, operation: UUID
    let cutoff: LedgerWireDay
    let timeZone: String
    let destination: PlanningWireCashSource?
    let destinationPeriod: LedgerWireBudgetPeriod?
    let confirmed: Bool
    init(_ value: NativeCashBudgetMoveInput) {
        budget = .init(value.budget); period = .init(value.period); allocation = .init(value.allocation)
        use = value.useID.rawValue; destinationAllocation = value.destinationAllocationID.rawValue
        operation = value.operationID; cutoff = .init(value.cutoff); timeZone = value.timeZoneIdentifier
        destination = value.destinationBudget.map { .init($0) }
        destinationPeriod = value.destinationPeriod.map { .init($0) }
        confirmed = value.confirmedProtectedRelease
    }
    func value() throws -> NativeCashBudgetMoveInput {
        let owner = try budget.value()
        let target = try destination?.value()
        // A stored period needs its budget; a damaged period fails the read instead of becoming no period.
        let movedPeriod = try destinationPeriod.map { period in
            guard let target else { throw LedgerPersistenceError.invalidArchive }
            return try period.value(schedule: target.plan.schedule)
        }
        return try .init(
            restoringUseID: .init(use), destinationAllocationID: .init(destinationAllocation), operationID: operation,
            budget: owner, period: period.value(schedule: owner.plan.schedule), allocation: allocation.value(),
            cutoff: cutoff.value(), timeZoneIdentifier: timeZone, destinationBudget: target,
            destinationPeriod: movedPeriod,
            confirmedProtectedRelease: confirmed)
    }
}
