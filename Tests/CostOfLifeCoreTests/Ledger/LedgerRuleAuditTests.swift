import CostOfLifeCore
import Foundation
import Testing

@Suite("Ledger rule audit regressions")
struct LedgerRuleAuditTests {
    @Test("A removed high-priority rule cannot override an effective rule")
    func removedRuleDoesNotWin() throws {
        let fixture = try LedgerFixture()
        let removed = try RecordMetadata(
            spaceID: fixture.metadata.spaceID, createdAt: fixture.metadata.createdAt,
            state: .trashed(removedAt: Date(timeIntervalSince1970: 100)))
        let high = try ClassificationRule(
            metadata: removed, priority: 0, conditions: [], action: .init(excludedFromReports: true))
        let effective = try ClassificationRule(
            metadata: fixture.metadata, priority: 1, conditions: [], action: .init(excludedFromReports: false))
        #expect(try ClassificationRule.resolveMatched([high, effective]) == effective.action)
        #expect(try ClassificationRule.resolveMatched([high]) == nil)
    }

    @Test("All matched rules must belong to one space before ranking")
    func foreignLowerPriorityRuleFails() throws {
        let fixture = try LedgerFixture()
        let local = try ClassificationRule(
            metadata: fixture.metadata, priority: 0, conditions: [], action: .init())
        let foreign = try ClassificationRule(
            metadata: RecordMetadata(spaceID: SpaceID(), createdAt: fixture.metadata.createdAt),
            priority: 1, conditions: [], action: .init())
        #expect(throws: DomainValidationError.scopeMismatch) {
            try ClassificationRule.resolveMatched([local, foreign])
        }
    }
}
