import Foundation
import Testing
import VeyrandiCore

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

    @Test("An archived rule is disabled and cannot override an active rule")
    func archivedRuleDoesNotWin() throws {
        let fixture = try LedgerFixture()
        let archived = try RecordMetadata(
            spaceID: fixture.metadata.spaceID, createdAt: fixture.metadata.createdAt, state: .archived)
        let better = try ClassificationRule(
            metadata: archived, priority: 0, conditions: [], action: .init(excludedFromReports: true))
        let active = try ClassificationRule(
            metadata: fixture.metadata, priority: 1, conditions: [], action: .init(excludedFromReports: false))
        #expect(try ClassificationRule.resolveMatched([better, active]) == active.action)
        #expect(try ClassificationRule.resolveMatched([better]) == nil)
    }

    @Test("A text condition needs visible text and a rule without conditions stays valid")
    func textConditionValidation() throws {
        let fixture = try LedgerFixture()
        #expect(throws: DomainValidationError.invalidValue("rule text condition")) {
            try ClassificationRule(
                metadata: fixture.metadata, priority: 1, conditions: [.textContains("  ")], action: .init())
        }
        #expect(throws: DomainValidationError.invalidValue("rule text condition")) {
            try ClassificationRule(
                metadata: fixture.metadata, priority: 1, conditions: [.currency(.eur), .textContains("")],
                action: .init())
        }
        _ = try ClassificationRule(
            metadata: fixture.metadata, priority: 1, conditions: [.textContains("coffee")], action: .init())
        _ = try ClassificationRule(metadata: fixture.metadata, priority: 1, conditions: [], action: .init())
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
