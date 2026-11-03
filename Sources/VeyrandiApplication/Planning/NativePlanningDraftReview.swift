import Foundation
public import VeyrandiCore

extension NativePlanningDraftContent {
    /// A raw intent can refer only to its closed owner and original operation, never another valid command.
    public func requireMatchingReview(_ command: LedgerCommand) throws {
        guard command.identity.operationID == operationID else { throw DomainValidationError.conflict }
        let matches: Bool
        switch self {
        case .budget(let input, _, _, _): matches = expenseBudgetMatches(input, command: command)
        case .cashBudget(let input, _, _): matches = cashBudgetMatches(input, command: command)
        case .goal(let input, _, _, _): matches = goalMatches(input, command: command)
        case .goalAssignment(let input, _):
            matches =
                command.operations.count == 1
                && command.operations.contains {
                    if case .receivedCashAssignment(let value) = $0 {
                        return value.allocation.id == input.allocationID
                            && value.allocation.target == input.goal.goal.target
                            && value.allocation.period == nil && value.allocation.assignment.source == input.source
                            && value.cutoff == input.cutoff
                            && clocksMatch(value.timeZoneIdentifier, input.timeZoneIdentifier)
                    }
                    return false
                }
        case .cashAssignment(let input, _):
            matches =
                command.operations.count == 1
                && command.operations.contains {
                    if case .receivedCashAssignment(let value) = $0 {
                        return value.allocation.id == input.allocationID
                            && value.allocation.target.id == input.budget.target.id
                            && value.allocation.period == input.period.definition.dates
                            && value.allocation.assignment.source == input.source
                            && value.cutoff == input.cutoff
                            && clocksMatch(value.timeZoneIdentifier, input.timeZoneIdentifier)
                    }
                    return false
                }
        case .cashUse(let input, _): matches = useMatches(input, command: command)
        }
        guard matches else { throw DomainValidationError.conflict }
    }

    private func clocksMatch(_ reviewed: String, _ raw: String) -> Bool {
        guard let accepted = DomainTimeZone.zone(for: reviewed), let input = DomainTimeZone.zone(for: raw) else {
            return false
        }
        return accepted.identifier == input.identifier
    }

    private func expenseBudgetMatches(_ input: NativeBudgetInput, command: LedgerCommand) -> Bool {
        guard command.operations.count == 1, case .budget(let plan) = command.operations[0] else { return false }
        let envelopes = plan.rules.filter { $0.limit != nil }.sorted { $0.rank < $1.rank }
        let shaped =
            input.envelopes.isEmpty
            ? envelopes.isEmpty
            : envelopes.count == input.envelopes.count && plan.rules.count == envelopes.count
                && zip(envelopes, input.envelopes).allSatisfy { rule, envelope in
                    rule.id == envelope.ruleID && rule.selection.categories.map(\.id) == [envelope.categoryID]
                }
        return plan.budget.id == input.budgetID && plan.budget.definition.mode == .expenseLimit
            && plan.budget.definition.currency == input.currency && shaped
    }

    private func cashBudgetMatches(_ input: NativeCashBudgetInput, command: LedgerCommand) -> Bool {
        let createsCategory: Bool
        if case .named = input.category { createsCategory = true } else { createsCategory = false }
        guard command.operations.count == (createsCategory ? 3 : 2),
            hasCashOwnerKinds(command.operations, createsCategory: createsCategory)
        else { return false }
        return command.operations.allSatisfy {
            switch $0 {
            case .fundingTarget(let target):
                return target.id == input.targetID && target.definition.purpose == .envelope
            case .budget(let plan):
                return plan.budget.id == input.budgetID && plan.budget.definition.mode == .cashAssignment
                    && plan.budget.definition.currency == input.currency && plan.fundingTarget?.id == input.targetID
                    && plan.rules.count == 1 && plan.rules.first?.id == input.ruleID
            case .category(let category): return createsCategory && category.id == input.categoryID
            default: return false
            }
        } && command.operations.contains { if case .fundingTarget = $0 { true } else { false } }
            && command.operations.contains { if case .budget = $0 { true } else { false } }
    }

    private func hasCashOwnerKinds(_ operations: [LedgerCommandOperation], createsCategory: Bool) -> Bool {
        operations.filter { if case .category = $0 { true } else { false } }.count == (createsCategory ? 1 : 0)
            && operations.filter { if case .fundingTarget = $0 { true } else { false } }.count == 1
            && operations.filter { if case .budget = $0 { true } else { false } }.count == 1
    }

    private func goalMatches(_ input: NativeGoalInput, command: LedgerCommand) -> Bool {
        guard command.operations.count == 2 else { return false }
        let goal = command.operations.contains {
            if case .goal(let value) = $0 { return value.id == input.goalID && value.target.id == input.targetID }
            return false
        }
        let target = command.operations.contains {
            if case .fundingTarget(let value) = $0 {
                return value.id == input.targetID && value.definition.purpose == .goal
                    && value.definition.target?.currency == input.currency
            }
            return false
        }
        return goal && target
    }

    private func useMatches(_ input: NativeCashBudgetUseInput, command: LedgerCommand) -> Bool {
        guard command.operations.count == 1, case .reviewedFundingUse(let value) = command.operations[0],
            value.use.id == input.useID, value.use.allocation.id == input.allocation.id,
            value.budget.id == input.budget.plan.budget.id, value.period.id == input.period.id,
            value.cutoff == input.cutoff, clocksMatch(value.timeZoneIdentifier, input.timeZoneIdentifier)
        else { return false }
        switch (input.choice, value.use.kind) {
        case (.consumed(_, let component), .consumed(let reference)): return component == reference.id
        case (.released(let expected), .released(let actual)): return expected == actual
        default: return false
        }
    }
}
