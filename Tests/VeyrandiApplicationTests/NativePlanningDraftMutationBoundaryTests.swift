import Foundation
import VeyrandiApplication
import VeyrandiCore

/// Changes one retained identity while preserving the original operation and scope.
extension NativePlanningDraftBoundaryFixture {
    static func changedOwner(_ content: NativePlanningDraftContent) throws -> NativePlanningDraftContent {
        switch content {
        case .budget(let input, let limit, let cap, _):
            return .budget(
                try .init(
                    restoringBudgetID: .init(), operationID: input.operationID, spaceID: input.spaceID,
                    original: nil, name: input.name, currency: input.currency, anchor: input.anchor,
                    horizonEnd: input.horizonEnd, cycle: input.cycle, rollover: input.rollover),
                limitText: limit, capText: cap)
        case .cashBudget(let input, let key, let name):
            return .cashBudget(
                try .init(
                    restoringBudgetID: input.budgetID, targetID: .init(), categoryID: input.categoryID,
                    ruleID: input.ruleID, operationID: input.operationID, spaceID: input.spaceID,
                    original: nil, name: input.name, currency: input.currency, category: input.category,
                    anchor: input.anchor, horizonEnd: input.horizonEnd, cycle: input.cycle),
                categoryKey: key, categoryName: name)
        case .goal(let input, let amount, let enabled, let date, let extras):
            return .goal(
                try .init(
                    restoringGoalID: input.goalID, targetID: .init(), operationID: input.operationID,
                    spaceID: input.spaceID, original: nil, name: input.name, currency: input.currency,
                    deadline: input.deadline), amountText: amount, deadlineEnabled: enabled, deadlineDate: date,
                extras: extras)
        case .goalAssignment(let input, let amount):
            return .goalAssignment(
                try .init(
                    restoringAllocationID: .init(), operationID: input.operationID, goal: input.goal,
                    cutoff: input.cutoff, timeZoneIdentifier: input.timeZoneIdentifier, source: input.source),
                amountText: amount)
        case .cashAssignment(let input, let amount):
            return .cashAssignment(
                try .init(
                    restoringAllocationID: .init(), operationID: input.operationID, budget: input.budget,
                    period: input.period, cutoff: input.cutoff, timeZoneIdentifier: input.timeZoneIdentifier,
                    source: input.source), amountText: amount)
        case .cashUse(let input, let amount):
            return .cashUse(
                try .init(
                    restoringUseID: .init(), operationID: input.operationID, budget: input.budget,
                    period: input.period, allocation: input.allocation, cutoff: input.cutoff,
                    timeZoneIdentifier: input.timeZoneIdentifier, choice: input.choice), amountText: amount)
        case .cashProposal(let input):
            return .cashProposal(
                try .init(
                    restoringOperationID: input.operationID, spaceID: input.spaceID, currency: input.currency,
                    cutoff: input.cutoff, timeZoneIdentifier: input.timeZoneIdentifier, lines: [], selected: [],
                    allowPartial: input.allowPartial))
        case .cashMove(let input, let amount):
            return .cashMove(
                try .init(
                    restoringUseID: .init(), destinationAllocationID: input.destinationAllocationID,
                    operationID: input.operationID, budget: input.budget, period: input.period,
                    allocation: input.allocation, cutoff: input.cutoff,
                    timeZoneIdentifier: input.timeZoneIdentifier, destinationBudget: input.destinationBudget,
                    destinationPeriod: input.destinationPeriod,
                    confirmedProtectedRelease: input.confirmedProtectedRelease), amountText: amount)
        }
    }

    static func changedRaw(_ content: NativePlanningDraftContent) -> NativePlanningDraftContent {
        switch content {
        case .budget(var input, _, let cap, _):
            input.name = "Corrected fortnight"; return .budget(input, limitText: "12.", capText: cap)
        case .cashBudget(var input, let key, let name):
            input.name = "Corrected food"; return .cashBudget(input, categoryKey: key, categoryName: name)
        case .goal(var input, _, let enabled, let date, let extras):
            input.name = "Corrected trip"
            return .goal(input, amountText: "12.", deadlineEnabled: enabled, deadlineDate: date, extras: extras)
        case .goalAssignment(var input, _):
            input.source = .pool; return .goalAssignment(input, amountText: "12.")
        case .cashAssignment(var input, _):
            input.source = nil; return .cashAssignment(input, amountText: "12.")
        case .cashUse(var input, _):
            input.choice = nil; return .cashUse(input, amountText: "12.")
        case .cashProposal(var input):
            input.allowPartial.toggle(); return .cashProposal(input)
        case .cashMove(var input, _):
            input.confirmedProtectedRelease.toggle(); return .cashMove(input, amountText: "12.")
        }
    }

    static func copy(
        _ draft: NativePlanningDraft, id: UUID? = nil, basis: CalculationReadBasis? = nil,
        locale: String? = nil, revision: Revision? = nil
    ) throws -> NativePlanningDraft {
        try .init(
            id: id ?? draft.id, sourceBasis: basis ?? draft.sourceBasis, units: draft.units,
            content: draft.content, inputLocaleIdentifier: locale ?? draft.inputLocaleIdentifier,
            revision: revision ?? draft.revision, preparedReference: draft.preparedReference)
    }

    static func changedBasis(_ basis: CalculationReadBasis, field: String) throws -> CalculationReadBasis {
        let space = field == "space" ? SpaceID() : basis.spaceID
        return try .init(
            spaceID: space, principal: field == "principal" ? .init() : basis.principal,
            storeID: field == "store" ? UUID() : basis.storeID,
            storeGeneration: field == "generation" ? basis.storeGeneration.advanced() : basis.storeGeneration,
            accessRevision: .init(
                spaceID: space,
                generation: field == "access"
                    ? basis.accessRevision.generation.advanced() : basis.accessRevision.generation))
    }
}
