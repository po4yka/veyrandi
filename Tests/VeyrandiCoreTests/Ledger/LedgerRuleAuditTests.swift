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

    @Test("Equal-rank compatible actions merge field by field in any input order")
    func compatibleActionsMerge() throws {
        let fixture = try LedgerFixture()
        let space = fixture.metadata.spaceID
        let categoryA = ScopedReference<VeyrandiCore.Category>(spaceID: space, id: .init())
        let categoryB = ScopedReference<VeyrandiCore.Category>(spaceID: space, id: .init())
        let tagX = ScopedReference<VeyrandiCore.Tag>(spaceID: space, id: .init())
        let tagY = ScopedReference<VeyrandiCore.Tag>(spaceID: space, id: .init())
        func rule(_ action: RuleAction) throws -> ClassificationRule {
            try ClassificationRule(metadata: fixture.metadata, priority: 1, conditions: [], action: action)
        }
        let withCategory = try rule(.init(category: categoryA, tags: [tagX]))
        let withTag = try rule(.init(tags: [tagY]))
        let expected = RuleAction(category: categoryA, tags: [tagX, tagY])
        #expect(try ClassificationRule.resolveMatched([withCategory, withTag]) == expected)
        #expect(try ClassificationRule.resolveMatched([withTag, withCategory]) == expected)

        let other = try rule(.init(category: categoryB))
        #expect(throws: DomainValidationError.conflict) {
            try ClassificationRule.resolveMatched([withCategory, other])
        }
        #expect(throws: DomainValidationError.conflict) {
            try ClassificationRule.resolveMatched([other, withCategory])
        }

        let excluding = try rule(.init(excludedFromReports: true))
        let merged = try ClassificationRule.resolveMatched([withCategory, excluding])
        #expect(merged == RuleAction(category: categoryA, tags: [tagX], excludedFromReports: true))
        #expect(try ClassificationRule.resolveMatched([excluding, withCategory]) == merged)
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
