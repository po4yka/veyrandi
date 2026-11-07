import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryArchivedCategoryTests {
    @Test func originalArchivedCategoryRemainsOnCorrectedAcceptedRecord() throws {
        let fixture = try NativeEntryFixture()
        let (book, event, category) = try archivedRecord(fixture)
        let draft = try NativeEntryDraft.editing(event, book: book)
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("40", currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        let corrected = try #require(accepted.events.first)
        #expect(corrected.id == event.id)
        #expect(corrected.content.classifications.first?.id == event.content.classifications.first?.id)
        #expect(corrected.content.classifications.first?.category?.id == category.id)
        #expect(accepted.catalog.categories.first?.metadata.state == .archived)
        let balance = try accepted.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day)
        let expected = try Money("460", currency: .eur)
        #expect(balance.basis == .anchored(expected))
    }

    @Test func freshAndRepeatedRecordsCannotSelectArchivedCategory() throws {
        let fixture = try NativeEntryFixture()
        let (book, event, category) = try archivedRecord(fixture)
        var fresh = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        fresh.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        fresh.category = .init(spaceID: fixture.space, id: category.id)
        let recent = try NativeEntryRecentOperation(event: event, book: book)
        let repeated = try NativeEntryDraft.repeating(
            recent, book: book, date: fixture.day, inputLocaleIdentifier: "en_US")
        for draft in [fresh, repeated] {
            #expect(throws: DomainValidationError.invalidState("unavailable entry category")) {
                try NativeEntryPreparation.prepare(
                    draft, amounts: .init(amount: Money("30", currency: .eur)), read: fixture.read(book),
                    deviceID: fixture.device, instant: fixture.instant)
            }
        }
    }

    @Test func editedRecordCannotAcquireAnotherArchivedCategory() throws {
        let fixture = try NativeEntryFixture()
        let (book, event, _) = try archivedRecord(fixture)
        let other = try VeyrandiCore.Category(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant, state: .archived), name: "Other",
            color: .housing)
        let current = try book.applying(fixture.command("other", [.category(other)]), at: fixture.instant).book
        var draft = try NativeEntryDraft.editing(event, book: current)
        draft.category = .init(spaceID: fixture.space, id: other.id)
        #expect(throws: DomainValidationError.invalidState("unavailable entry category")) {
            try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money("40", currency: .eur)), read: fixture.read(current),
                deviceID: fixture.device, instant: fixture.instant)
        }
        #expect(current.events == book.events)
    }

    private func archivedRecord(
        _ fixture: NativeEntryFixture
    ) throws -> (LedgerBook, LedgerEvent, VeyrandiCore.Category) {
        let category = try VeyrandiCore.Category(metadata: fixture.source.metadata, name: "Groceries", color: .housing)
        let cash = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let book = try cash.applying(fixture.command("category", [.category(category)]), at: fixture.instant).book
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.category = .init(spaceID: fixture.space, id: category.id)
        let entry = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("30", currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant)
        let spent = try book.applying(entry.command, at: fixture.instant).book
        let archived = try VeyrandiCore.Category(
            id: category.id,
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant, state: .archived),
            name: category.name, color: .housing)
        let expected = ExpectedLedgerRevision(
            target: .category(.init(spaceID: fixture.space, id: category.id)), revision: category.metadata.revision)
        let identity = try CommandIdentity(payloadDigest: "archive", expectedRevisions: [expected])
        let command = try fixture.command("archive", [.category(archived)], identity: identity)
        let current = try spent.applying(command, at: fixture.instant).book
        return (current, try #require(current.events.first), try #require(current.catalog.categories.first))
    }
}
