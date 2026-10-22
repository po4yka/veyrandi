import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryTagTests {
    @Test func correctionAndRepeatRetainComponentTagsWithoutReusingTargets() throws {
        let fixture = try NativeLedgerFixture()
        let original = try fixture.transfer()
        let tag = try Tag(metadata: original.metadata, name: "Work")
        let tagRef = ScopedReference<VeyrandiCore.Tag>(spaceID: fixture.space, id: tag.id)
        let principal = try #require(original.components.first { $0.purpose == .transferPrincipal })
        let link = try TagLink(
            target: .component(.init(spaceID: fixture.space, id: principal.id)), tag: tagRef)
        let event = try LedgerEvent(
            id: original.id, metadata: original.metadata, dates: original.dates,
            content: .init(components: original.components, movements: original.movements, tagLinks: [link]))
        let setup = try fixture.command("tagged transfer", fixture.setup().operations + [.tag(tag), .event(event)])
        let book = try LedgerBook(spaceID: fixture.space).applying(setup, at: fixture.instant).book
        let recent = try NativeEntryRecentOperation(event: event, book: book)
        let repeated = try NativeEntryDraft.repeating(
            recent, book: book, date: fixture.day, inputLocaleIdentifier: "en_US")
        let amounts = try NativeEntryAmounts(
            amount: Money("100", currency: .eur), received: Money("100", currency: .eur),
            fee: Money("2", currency: .eur))
        let next = try NativeEntryPreparation.prepare(
            repeated, amounts: amounts, read: fixture.read(book), deviceID: fixture.device, instant: fixture.instant)
        let twice = try book.applying(next.command, at: fixture.instant).book
        let copy = try #require(twice.events.first { $0.id == repeated.eventID })
        #expect(copy.id != event.id)
        let copiedLink = try TagLink(
            target: .component(.init(spaceID: fixture.space, id: repeated.componentID)), tag: tagRef)
        #expect(copy.content.tagLinks == [copiedLink])
        #expect(twice.events.first { $0.id == event.id } == event)
        let archived = try Tag(
            id: tag.id,
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant, state: .archived), name: tag.name)
        let archive = try NativeCatalogPreparation.prepare(
            .tag(archived), read: fixture.read(book), deviceID: fixture.device, at: fixture.instant,
            operationID: UUID())
        let retained = try book.applying(archive, at: fixture.instant).book
        let correction = try NativeEntryDraft.editing(event, book: retained)
        let prepared = try NativeEntryPreparation.prepare(
            correction, amounts: amounts, read: fixture.read(retained), deviceID: fixture.device,
            instant: fixture.instant)
        let corrected = try retained.applying(prepared.command, at: fixture.instant).book
        #expect(corrected.events.first?.content.tagLinks == [link])
        #expect(throws: DomainValidationError.invalidState("unavailable entry tag")) {
            try NativeEntryPreparation.prepare(
                repeated, amounts: amounts, read: fixture.read(retained), deviceID: fixture.device,
                instant: fixture.instant)
        }
    }
}
