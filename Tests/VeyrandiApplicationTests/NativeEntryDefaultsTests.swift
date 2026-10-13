import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryDefaultsTests {
    @Test func noDefaultDoesNotInferFirstAccountOrCurrency() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let defaults = try NativeEntryDefaults()
        #expect(defaults.selection(in: book) == .unassigned)
    }

    @Test func selectionHasExactSpaceAndOriginalUnitCurrency() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let ref = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let defaults = try NativeEntryDefaults().selecting(ref, in: book)
        #expect(defaults.selection(in: book) == .available(fixture.sourceUnit))
        let foreign = try LedgerBook(spaceID: SpaceID())
        #expect(defaults.selection(in: foreign) == .unassigned)
        #expect(throws: DomainValidationError.scopeMismatch) { try defaults.selecting(ref, in: foreign) }
    }

    @Test func archivedDefaultRemainsUnavailableWithoutPickingAnother() throws {
        let fixture = try NativeEntryFixture()
        let ref = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let defaults = try NativeEntryDefaults(mode: .fullForm, defaultUnits: [ref])
        let archived = try Account(
            id: fixture.source.id,
            metadata: RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant, state: .archived),
            name: fixture.source.name, type: fixture.source.type)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [archived, fixture.destination],
            units: [fixture.sourceUnit, fixture.destinationUnit])
        #expect(defaults.selection(in: book) == .unavailable(ref))
        #expect(throws: DomainValidationError.invalidState("inactive default account")) {
            try defaults.selecting(ref, in: book)
        }
    }

    @Test func changingOneBookPreservesOtherBookDefault() throws {
        let first = try NativeEntryFixture(), second = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: first.space).applying(first.setup(), at: first.instant).book
        let foreign = ScopedReference<AccountUnit>(spaceID: second.space, id: second.sourceUnit.id)
        let selected = ScopedReference<AccountUnit>(spaceID: first.space, id: first.destinationUnit.id)
        let before = try NativeEntryDefaults(mode: .amountFirst, defaultUnits: [foreign])
        let after = try before.selecting(selected, in: book)
        #expect(after.defaultUnits == [foreign, selected])
        let cleared = try after.selecting(nil, in: book)
        #expect(cleared.defaultUnits == [foreign])
        #expect(cleared.mode == .amountFirst)
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try NativeEntryDefaults(defaultUnits: [selected, selected])
        }
    }
}
