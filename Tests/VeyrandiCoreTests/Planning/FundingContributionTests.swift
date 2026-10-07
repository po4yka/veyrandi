import Testing
import VeyrandiCore

struct FundingContributionTests {
    @Test func byDateResidualSuggestionsConserveAllMinorUnits() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let target = try FundingTarget(
            metadata: metadata, name: "Trip",
            definition: FundingDefinition(
                purpose: .plan, target: Money("100", currency: .eur), policy: .amountByDate(executionDay(7))))
        let input = try FundingContributionInput(
            asOf: executionDay(), slots: [executionDay(6), executionDay(4), executionDay(5)])
        let plan = try FundingEngine.contributions(target: target, funded: Money(.zero, currency: .eur), input: input)
        #expect(plan.suggestions.map(\.money.amount.canonicalString) == ["33.34", "33.33", "33.33"])
    }

    @Test func zeroMinimumReserveDoesNotHideAMissingTargetAmount() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let target = try FundingTarget(
            metadata: metadata, name: "Trip",
            definition: FundingDefinition(
                purpose: .plan, policy: .topUp, minimumReserve: Money("0", currency: .eur)))
        let input = try FundingContributionInput(asOf: executionDay(), slots: [executionDay(5)])
        let plan = try FundingEngine.contributions(target: target, funded: Money("10", currency: .eur), input: input)
        #expect(plan.unavailable == "missing target amount")
        #expect(plan.remainingNeed == nil)
        #expect(plan.suggestions.isEmpty)
    }
}
