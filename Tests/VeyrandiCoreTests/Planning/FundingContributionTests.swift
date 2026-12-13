import Foundation
import Testing
import VeyrandiCore

struct FundingContributionTests {
    @Test func byDateResidualSuggestionsConserveAllMinorUnits() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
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
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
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

    @Test func fixedAndRecurringPoliciesSuggestNothingForAFundedTarget() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let slots = try [executionDay(5), executionDay(6)]
        let fifty = try Money("50", currency: .eur)
        let recurring = ContributionPolicy.recurring(ScopedReference(spaceID: metadata.spaceID, id: EntityID()))
        let input = try FundingContributionInput(
            asOf: executionDay(), slots: slots,
            recurringAmounts: Dictionary(uniqueKeysWithValues: slots.map { ($0, fifty) }))
        for policy in [ContributionPolicy.fixed(fifty), recurring] {
            let target = try FundingTarget(
                metadata: metadata, name: "Trip",
                definition: FundingDefinition(purpose: .plan, target: Money("100", currency: .eur), policy: policy))
            let funded = try FundingEngine.contributions(
                target: target, funded: Money("100", currency: .eur), input: input)
            #expect(funded.suggestions.isEmpty)
            #expect(funded.unavailable == nil)
            #expect(funded.remainingNeed?.isZero == true)

            let open = try FundingEngine.contributions(
                target: target, funded: Money("40", currency: .eur), input: input)
            #expect(open.suggestions.map(\.money) == [fifty, fifty])
        }
    }

    @Test func fixedPolicyWithoutATargetAmountStillSuggestsTheStatedAmount() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let fifty = try Money("50", currency: .eur)
        let target = try FundingTarget(
            metadata: metadata, name: "Habit",
            definition: FundingDefinition(purpose: .plan, policy: .fixed(fifty)))
        let input = try FundingContributionInput(asOf: executionDay(), slots: [executionDay(5)])
        let plan = try FundingEngine.contributions(target: target, funded: Money("10", currency: .eur), input: input)
        #expect(plan.remainingNeed == nil)
        #expect(plan.suggestions.map(\.money) == [fifty])
    }
}
