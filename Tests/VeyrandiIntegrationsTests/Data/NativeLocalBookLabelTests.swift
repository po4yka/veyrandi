import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

struct NativeLocalBookLabelTests {
    @Test func actualRestoredBooksStayDistinctAcrossSelectionAndLocales() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let registry = try fixture.registry(), initial = try await registry.read()
        let first = try NativeReviewedLocalRestore.prepare(
            archive: fixture.disk.archive, registry: initial, authority: .selectedBook(fixture.source.basis),
            names: ["I owe 500 EUR outgoing"])
        let firstAccepted = try await registry.restore(first, at: Date())
        let firstBook = try #require(firstAccepted.registry.books.last)
        let firstSource = try await read(firstBook, fixture: fixture)
        let second = try NativeReviewedLocalRestore.prepare(
            archive: fixture.disk.archive, registry: firstAccepted.registry,
            authority: .selectedBook(firstSource.basis),
            names: ["I am owed 500 EUR incoming"])
        let accepted = try await registry.restore(second, at: Date())
        let labels = try NativeLocalBookLabels(fullRegistryBooks: accepted.registry.books)
        #expect(accepted.registry.books.count == 3)
        let names = ["Synthetic restore owner", "I owe 500 EUR outgoing", "I am owed 500 EUR incoming"]
        for (index, book) in accepted.registry.books.enumerated() {
            #expect(try labels.label(for: book, hidden: false, locale: Locale(identifier: "en_US")) == names[index])
            #expect(
                try labels.label(for: book, hidden: true, locale: Locale(identifier: "en_US"))
                    == "Local space \(index + 1)")
            #expect(
                try labels.label(spaceID: book.spaceID, hidden: true, locale: Locale(identifier: "ru_RU"))
                    == "Локальное пространство \(index + 1)")
        }
        let selectedBook = try #require(accepted.registry.books.last),
            source = try await read(selectedBook, fixture: fixture)
        let review = try await registry.prepareSelection(spaceID: firstBook.spaceID, source: source.basis)
        let switched = try await registry.select(review, at: Date())
        let after = try NativeLocalBookLabels(fullRegistryBooks: switched.registry.books)
        #expect(
            switched.registry.books == accepted.registry.books && switched.registry.selectedSpaceID == firstBook.spaceID
        )
        #expect(try after.label(for: firstBook, hidden: true, locale: Locale(identifier: "en_US")) == "Local space 2")
        #expect(try labels.label(for: firstBook, hidden: true, locale: Locale(identifier: "en_US")) == "Local space 2")
        let foreign = try NativeLocalBook(
            spaceID: firstBook.spaceID, storeID: UUID(), name: "Foreign 500 EUR", location: firstBook.location)
        #expect(throws: DomainValidationError.conflict) {
            try labels.label(for: foreign, hidden: true, locale: Locale(identifier: "en_US"))
        }
        #expect(throws: DomainValidationError.conflict) {
            try labels.label(spaceID: .init(), hidden: true, locale: Locale(identifier: "en_US"))
        }
        #expect(throws: DomainValidationError.invalidValue("local book label descriptors")) {
            try NativeLocalBookLabels(fullRegistryBooks: [firstBook, firstBook])
        }
    }

    @Test func originalFileOrderDoesNotBorrowCurrentRegistryOrdinals() throws {
        let first = SpaceID(), second = SpaceID()
        #expect(
            try NativeLocalBookLabels.originalScopeLabel(
                spaceID: second, orderedSpaceIDs: [second, first], locale: Locale(identifier: "en_US"))
                == "Local space 1")
        #expect(
            try NativeLocalBookLabels.originalScopeLabel(
                spaceID: first, orderedSpaceIDs: [second, first], locale: Locale(identifier: "ru_RU"))
                == "Локальное пространство 2")
        #expect(throws: DomainValidationError.conflict) {
            try NativeLocalBookLabels.originalScopeLabel(
                spaceID: .init(), orderedSpaceIDs: [first, second], locale: .current)
        }
        #expect(throws: DomainValidationError.invalidValue("original file source order")) {
            try NativeLocalBookLabels.originalScopeLabel(
                spaceID: first, orderedSpaceIDs: [first, first], locale: .current)
        }
    }

    @Test(arguments: ["space", "store", "location"])
    func duplicateDescriptorIdentityFailsClosed(kind: String) throws {
        let book = try NativeLocalBook(
            spaceID: .init(), storeID: UUID(), name: "Exact visible 500 outgoing",
            location: .restored(directoryID: UUID()))
        let other = try NativeLocalBook(
            spaceID: kind == "space" ? book.spaceID : .init(), storeID: kind == "store" ? book.storeID : UUID(),
            name: "Another 500 incoming", location: kind == "location" ? book.location : .restored(directoryID: UUID()))
        #expect(throws: DomainValidationError.invalidValue("local book label descriptors")) {
            try NativeLocalBookLabels(fullRegistryBooks: [book, other])
        }
        let projection = try NativeLocalBookLabels(fullRegistryBooks: [book])
        let renamed = try NativeLocalBook(
            spaceID: book.spaceID, storeID: book.storeID, name: "Changed name", location: book.location)
        #expect(throws: DomainValidationError.conflict) {
            try projection.label(for: renamed, hidden: false, locale: .current)
        }
    }

    private func read(_ book: NativeLocalBook, fixture: RestoreRestartFixture) async throws -> FinancialEngineRead {
        try await SwiftDataLedgerRepository(
            storeURL: book.ledgerURL(in: fixture.disk.root), spaceID: book.spaceID, localOwner: fixture.owner,
            clock: Date.init
        ).read(spaceID: book.spaceID)
    }
}
