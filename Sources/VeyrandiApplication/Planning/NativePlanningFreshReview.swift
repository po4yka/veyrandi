import Foundation

extension NativeBudgetInput {
    public func startingFreshReview() throws -> Self {
        try .init(
            restoringBudgetID: budgetID, operationID: UUID(), spaceID: spaceID, original: original,
            name: name, currency: currency, anchor: anchor, horizonEnd: horizonEnd, cycle: cycle, rollover: rollover,
            envelopes: envelopes)
    }
}
extension NativeCashBudgetInput {
    public func startingFreshReview() throws -> Self {
        try .init(
            restoringBudgetID: budgetID, targetID: targetID, categoryID: categoryID, ruleID: ruleID,
            operationID: UUID(), spaceID: spaceID, original: original, name: name, currency: currency,
            category: category, anchor: anchor, horizonEnd: horizonEnd, cycle: cycle, rule: rule)
    }
}
extension NativeGoalInput {
    public func startingFreshReview() throws -> Self {
        try .init(
            restoringGoalID: goalID, targetID: targetID, operationID: UUID(), spaceID: spaceID, original: original,
            name: name, currency: currency, deadline: deadline, account: account, minimumReserve: minimumReserve,
            monthlyContribution: monthlyContribution)
    }
}
