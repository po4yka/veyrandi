import Foundation
import Testing
import VeyrandiCore

struct FundingContributionEdgeTests {
    @Test func completedTargetNeedsNoContributionAfterItsDeadline() throws {
        let today = try FinancialDate(year: 2026, month: 10, day: 1)
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let money = try Money("100", currency: .usd)
        let definition = try FundingDefinition(
            purpose: .goal, target: money, policy: .amountByDate(today.adding(days: -1)))
        let target = try FundingTarget(metadata: metadata, name: "Complete", definition: definition)
        let plan = try FundingEngine.contributions(
            target: target, funded: money, input: FundingContributionInput(asOf: today, slots: []))
        #expect(plan.suggestions.isEmpty)
        #expect(plan.remainingNeed?.isZero == true)
        #expect(plan.unavailable == nil)
    }
}
