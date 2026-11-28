import Foundation
public import VeyrandiCore

extension NativePlanningDraftContent {
    public func requireMatchingReview(  // swiftlint:disable:this cyclomatic_complexity
        _ command: LedgerCommand
    ) throws {
        guard command.identity.operationID == operationID else { throw DomainValidationError.conflict }
        let matches: Bool
        switch self {
        case .budget(let input, _, _, _): matches = expenseBudgetMatches(input, command: command)
        case .cashBudget(let input, _, _): matches = cashBudgetMatches(input, command: command)
        case .goal(let input, _, _, _, _): matches = goalMatches(input, command: command)
        case .goalAssignment(let input, _):
            let transfer = command.operations.contains {
                if case .event(let event) = $0 { return event.id == input.transferEventID }
                return false
            }
            matches =
                command.operations.count == (input.transferFrom == nil ? 1 : 2)
                && (input.transferFrom == nil || transfer)
                && command.operations.contains {
                    if case .receivedCashAssignment(let value) = $0 {
                        return value.allocation.id == input.allocationID
                            && value.allocation.target == input.goal.goal.target
                            && value.allocation.period == input.period
                            && value.allocation.assignment.source == input.source
                            && value.allocation.assignment.protected == input.protected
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
        case .cashProposal(let input): matches = proposalMatches(input, command: command)
        case .cashMove(let input, _): matches = moveMatches(input, command: command)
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
        let typed = input.envelopes.filter { $0.newCategoryName != nil }.map(\.categoryID)
        let created = command.operations.dropLast().map { operation -> EntityID<VeyrandiCore.Category>? in
            if case .category(let category) = operation { category.id } else { nil }
        }
        guard case .budget(let plan)? = command.operations.last, created == typed else { return false }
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
            case .fundingTarget(let target): return cashTargetMatches(input, target: target)
            case .budget(let plan): return cashPlanMatches(input, plan: plan)
            case .category(let category): return createsCategory && category.id == input.categoryID
            default: return false
            }
        } && command.operations.contains { if case .fundingTarget = $0 { true } else { false } }
            && command.operations.contains { if case .budget = $0 { true } else { false } }
    }

    private func cashTargetMatches(_ input: NativeCashBudgetInput, target: FundingTarget) -> Bool {
        guard let currency = input.currency, target.id == input.targetID else { return false }
        do {
            return try input.rule.definition(currency: currency) == target.definition
        } catch {
            return false
        }
    }

    private func cashPlanMatches(_ input: NativeCashBudgetInput, plan: BudgetPlan) -> Bool {
        plan.budget.id == input.budgetID && plan.budget.definition.mode == .cashAssignment
            && plan.budget.definition.currency == input.currency && plan.fundingTarget?.id == input.targetID
            && plan.rules.count == 1 && plan.rules.first?.id == input.ruleID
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

    private func proposalMatches(_ input: NativeCashBudgetProposalInput, command: LedgerCommand) -> Bool {
        guard command.operations.count == 1, case .reviewedFundingProposal(let value) = command.operations[0],
            value.currency == input.currency, value.cutoff == input.cutoff,
            clocksMatch(value.timeZoneIdentifier, input.timeZoneIdentifier)
        else { return false }
        let selected = input.lines.filter { input.selected.contains($0.id) }
        return value.allocations.allSatisfy { allocation in
            selected.contains {
                $0.allocationID == allocation.id && $0.source.target.id == allocation.target.id
                    && $0.period.definition.dates == allocation.period
                    && allocation.assignment.money.amount <= $0.requested.amount
            }
        }
    }

    private func moveMatches(_ input: NativeCashBudgetMoveInput, command: LedgerCommand) -> Bool {
        guard command.operations.count == 1, case .reviewedFundingMove(let value) = command.operations[0],
            case .reassigned(let target, let confirmed) = value.use.kind,
            value.use.id == input.useID, value.use.allocation.id == input.allocation.id,
            value.destination.id == input.destinationAllocationID,
            value.sourceBudget.id == input.budget.plan.budget.id, value.sourcePeriod.id == input.period.id,
            value.destinationBudget.id == input.destinationBudget?.plan.budget.id,
            value.destinationPeriod.id == input.destinationPeriod?.id,
            target.id == input.destinationBudget?.target.id, confirmed == input.confirmedProtectedRelease,
            value.cutoff == input.cutoff, clocksMatch(value.timeZoneIdentifier, input.timeZoneIdentifier)
        else { return false }
        return true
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
