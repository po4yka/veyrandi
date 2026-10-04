import CostOfLifeCore
import Testing

struct RemainingGoalTests {
    @Test func goalUsesCapturedFundingTarget() throws {
        let fixture = try FinancialEngineFixture()
        let original = try FundingTarget(
            metadata: fixture.metadata, name: "Goal",
            definition: .init(purpose: .goal, target: Money("500", currency: .usd)))
        let forged = try FundingTarget(
            id: original.id, metadata: fixture.metadata, name: "Goal",
            definition: .init(purpose: .goal, target: Money("1000", currency: .usd)))
        let reference = ScopedReference<FundingTarget>(spaceID: fixture.metadata.spaceID, id: original.id)
        let goal = try SavingsGoal(metadata: fixture.metadata, target: reference)
        var records = FundingRecords()
        records.targets = [original]
        records.allocations.append(
            try FundingAllocation(
                metadata: fixture.metadata, target: reference,
                assignment: .init(money: Money("300", currency: .usd)))
        )
        let read = try fixture.read().fundingRead(cutoff: fixture.day, reportingCurrency: .usd, records: records)
        let funding = try FundingEngine.evaluate(read: read, currentReadBasis: fixture.basis)
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        #expect(throws: DomainValidationError.self) {
            try GoalProgress.evaluate(
                goal: goal, target: forged, funding: funding, context: context, current: fixture.basis)
        }
    }
    @Test(arguments: [["500", "300", "200", "0"], ["200", "300", "0", "100"], ["0", "300", "0", "300"]])
    func progressUsesOutstandingAssignmentOnce(values: [String]) throws {
        let fixture = try FinancialEngineFixture()
        let target = try FundingTarget(
            metadata: fixture.metadata, name: "Shared",
            definition: .init(purpose: .goal, target: Money(values[0], currency: .usd)))
        let reference = ScopedReference<FundingTarget>(spaceID: fixture.metadata.spaceID, id: target.id)
        let goal = try SavingsGoal(metadata: fixture.metadata, target: reference)
        var records = FundingRecords()
        records.targets = [target]
        records.allocations.append(
            try FundingAllocation(
                metadata: fixture.metadata, target: reference,
                assignment: .init(money: Money(values[1], currency: .usd))
            ))
        let read = try fixture.read().fundingRead(cutoff: fixture.day, reportingCurrency: .usd, records: records)
        let funding = try FundingEngine.evaluate(read: read, currentReadBasis: fixture.basis)
        let context = try FinancialCalculationContext(
            basis: fixture.basis, cutoff: fixture.day, reportingCurrency: .usd)
        let result = try GoalProgress.evaluate(
            goal: goal, target: target, funding: funding, context: context, current: fixture.basis)
        #expect(result.value?.funded.value == ExactRational(try ExactDecimal(values[1])))
        #expect(result.value?.needed?.value == ExactRational(try ExactDecimal(values[2])))
        #expect(result.value?.overfunded?.value == ExactRational(try ExactDecimal(values[3])))
        if values[0] == "0" { #expect(result.value?.ratio == nil) }
    }

}
