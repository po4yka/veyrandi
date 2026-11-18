import VeyrandiCore

extension NativePlanningDraft {
    /// Editing raw fields cannot replace the retained owner, origin or prepared command.
    public func requireContinuation(of prior: NativePlanningDraft) throws {
        guard id == prior.id, sourceBasis == prior.sourceBasis, units == prior.units,
            inputLocaleIdentifier == prior.inputLocaleIdentifier, revision == prior.revision,
            content.operationID == prior.content.operationID, content.retainsIntent(of: prior.content),
            prior.preparedReference == nil || self == prior
        else { throw DomainValidationError.conflict }
    }
}

extension NativePlanningDraftContent {
    fileprivate func retainsIntent(of prior: Self) -> Bool {
        switch (self, prior) {
        case (.budget(let current, _, _, _), .budget(let old, _, _, _)):
            current.budgetID == old.budgetID && current.original == old.original
        case (.cashBudget(let current, _, _), .cashBudget(let old, _, _)):
            current.budgetID == old.budgetID && current.targetID == old.targetID
                && current.categoryID == old.categoryID && current.ruleID == old.ruleID
                && current.original == old.original
        case (.goal(let current, _, _, _, _), .goal(let old, _, _, _, _)):
            current.goalID == old.goalID && current.targetID == old.targetID && current.original == old.original
        case (.goalAssignment(let current, _), .goalAssignment(let old, _)):
            current.goal == old.goal && current.allocationID == old.allocationID
                && current.cutoff == old.cutoff && current.timeZoneIdentifier == old.timeZoneIdentifier
        case (.cashAssignment(let current, _), .cashAssignment(let old, _)):
            current.budget == old.budget && current.period == old.period && current.allocationID == old.allocationID
                && current.cutoff == old.cutoff && current.timeZoneIdentifier == old.timeZoneIdentifier
        case (.cashUse(let current, _), .cashUse(let old, _)):
            current.budget == old.budget && current.period == old.period && current.allocation == old.allocation
                && current.useID == old.useID && current.cutoff == old.cutoff
                && current.timeZoneIdentifier == old.timeZoneIdentifier
        case (.cashProposal(let current), .cashProposal(let old)):
            current.lines == old.lines && current.currency == old.currency && current.cutoff == old.cutoff
                && current.timeZoneIdentifier == old.timeZoneIdentifier
        case (.cashMove(let current, _), .cashMove(let old, _)):
            current.budget == old.budget && current.period == old.period && current.allocation == old.allocation
                && current.useID == old.useID && current.destinationAllocationID == old.destinationAllocationID
                && current.cutoff == old.cutoff && current.timeZoneIdentifier == old.timeZoneIdentifier
        default: false
        }
    }
}
