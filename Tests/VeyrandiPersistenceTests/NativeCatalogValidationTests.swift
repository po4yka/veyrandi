import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeCatalogValidationTests {
    @Test func orderCycleDuplicateNameAndForeignScopeAreCheckedBeforeAcceptance() throws {
        let fixture = try NativeLedgerFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let first = try VeyrandiCore.Category(metadata: metadata, name: "Food", color: .housing)
        let second = try VeyrandiCore.Category(metadata: metadata, name: "Travel", color: .housing)
        let book = try LedgerBook(spaceID: fixture.space, catalog: .init(categories: [first, second]))
        let command = try NativeCatalogPreparation.prepare(
            .categoryOrder([second.id, first.id]), read: fixture.read(book), deviceID: fixture.device,
            at: fixture.instant, operationID: UUID())
        let ordered = try book.applying(command, at: fixture.instant).book
        #expect(ordered.catalog.categories.map(\.name) == ["Travel", "Food"])
        #expect(ordered.catalog.categories.allSatisfy { $0.metadata.revision.rawValue == 1 })
        #expect(try LedgerArchive.decode(LedgerArchive.encode(ordered), spaceID: fixture.space) == ordered)
        #expect(throws: (any Error).self) {
            try NativeCatalogPreparation.prepare(
                .categoryOrder([first.id]), read: fixture.read(book), deviceID: fixture.device,
                at: fixture.instant, operationID: UUID())
        }
        let duplicate = try VeyrandiCore.Category(metadata: metadata, name: "food", color: .housing)
        #expect(throws: DomainValidationError.conflict) {
            try NativeCatalogPreparation.prepare(
                .category(duplicate), read: fixture.read(book), deviceID: fixture.device,
                at: fixture.instant, operationID: UUID())
        }
        let foreign = try Tag(metadata: .init(spaceID: SpaceID(), createdAt: fixture.instant), name: "Foreign")
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeCatalogPreparation.prepare(
                .tag(foreign), read: fixture.read(book), deviceID: fixture.device,
                at: fixture.instant, operationID: UUID())
        }
        let child = try VeyrandiCore.Category(
            id: second.id, metadata: metadata, name: second.name,
            parent: .init(
                spaceID: fixture.space,
                id: first.id), color: .housing)
        let hierarchy = try LedgerBook(spaceID: fixture.space, catalog: .init(categories: [first, child]))
        let cycle = try VeyrandiCore.Category(
            id: first.id, metadata: metadata, name: first.name,
            parent: .init(
                spaceID: fixture.space,
                id: second.id), color: .housing)
        #expect(throws: (any Error).self) {
            try NativeCatalogPreparation.prepare(
                .category(cycle), read: fixture.read(hierarchy), deviceID: fixture.device,
                at: fixture.instant, operationID: UUID())
        }
    }

    @Test func archiveKeepsExistingClassificationButRejectsANewUse() throws {
        let fixture = try NativeLedgerFixture()
        let category = try VeyrandiCore.Category(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant), name: "Food", color: .housing)
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let command = try NativeCatalogPreparation.prepare(
            .category(category), read: fixture.read(book), deviceID: fixture.device,
            at: fixture.instant, operationID: UUID())
        book = try book.applying(command, at: fixture.instant).book
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.category = .init(spaceID: fixture.space, id: category.id)
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("5", currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant)
        book = try book.applying(prepared.command, at: fixture.instant).book
        let archived = try VeyrandiCore.Category(
            id: category.id, metadata: .init(spaceID: fixture.space, createdAt: fixture.instant, state: .archived),
            name: category.name, color: .housing)
        let archive = try NativeCatalogPreparation.prepare(
            .category(archived), read: fixture.read(book), deviceID: fixture.device,
            at: fixture.instant, operationID: UUID())
        book = try book.applying(archive, at: fixture.instant).book
        #expect(book.events.first?.content.classifications.first?.category?.id == category.id)
        #expect(throws: (any Error).self) {
            try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money("5", currency: .eur)), read: fixture.read(book),
                deviceID: fixture.device, instant: fixture.instant)
        }
        let event = try #require(book.events.first)
        let correction = try NativeEntryDraft.editing(event, book: book)
        _ = try NativeEntryPreparation.prepare(
            correction, amounts: .init(amount: Money("6", currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant)
    }
}
