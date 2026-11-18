import Testing

@testable import VeyrandiCore

@Suite("Occurrence uniqueness")
struct OccurrenceUniquenessTests {
    let fixture = ObligationCalendarLifecycleTests()

    func rule() throws -> RecurrenceRule {
        try fixture.januaryDaily(ruleState: .active, termsState: .active).0
    }

    @Test func sameRuleAndSlotWithDifferentTermsIsNotUnique() throws {
        let rule = try rule()
        let slot = try fixture.day(2024, 1, 1)
        let first = try fixture.occurrence(rule: rule, slot: slot)
        let other = try fixture.occurrence(rule: rule, slot: slot, terms: EntityID(), outcome: .skipped)
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try Occurrence.validateUniqueSlots([first, other])
        }
        try Occurrence.validateUniqueKeys([first, other])
    }

    @Test func trashedOccurrenceDoesNotHoldTheSlot() throws {
        let rule = try rule()
        let slot = try fixture.day(2024, 1, 1)
        let trashed = try fixture.occurrence(rule: rule, slot: slot, state: fixture.trashedState, outcome: .skipped)
        let effective = try fixture.occurrence(rule: rule, slot: slot, terms: EntityID())
        try Occurrence.validateUniqueSlots([trashed, effective])
        let nextDay = try fixture.occurrence(rule: rule, slot: fixture.day(2024, 1, 2))
        try Occurrence.validateUniqueSlots([effective, nextDay])
    }

    @Test func termsOfAnotherSpaceAreRejected() throws {
        let rule = try rule()
        let key = OccurrenceKey(
            rule: ScopedReference(spaceID: rule.metadata.spaceID, id: rule.id),
            terms: ScopedReference(spaceID: SpaceID(), id: rule.terms[0].id), slot: try fixture.day(2024, 1, 1))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try Occurrence(metadata: fixture.metadata(rule.metadata.spaceID), key: key)
        }
    }

    @Test func keysMustBeUniqueByIdAndByFullKey() throws {
        let rule = try rule()
        let slot = try fixture.day(2024, 1, 1)
        let first = try fixture.occurrence(rule: rule, slot: slot)
        let sameKey = try fixture.occurrence(rule: rule, slot: slot)
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try Occurrence.validateUniqueKeys([first, sameKey])
        }
        let sameID = try Occurrence(
            id: first.id, metadata: first.metadata,
            key: fixture.occurrence(rule: rule, slot: fixture.day(2024, 1, 2)).key)
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try Occurrence.validateUniqueKeys([first, sameID])
        }
    }
}
