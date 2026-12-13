public import VeyrandiCore

public protocol NativePlanningReview: Equatable, Sendable {
    var command: LedgerCommand { get }
    var expectedBasis: CalculationReadBasis { get }
}

extension NativeBudgetPrepared: NativePlanningReview {}
extension NativeGoalPrepared: NativePlanningReview {}
extension NativeGoalAssignmentPrepared: NativePlanningReview {}
extension NativeCashBudgetPrepared: NativePlanningReview {}
extension NativeCashBudgetUsePrepared: NativePlanningReview {}
extension NativeCashBudgetAssignmentPrepared: NativePlanningReview {}
