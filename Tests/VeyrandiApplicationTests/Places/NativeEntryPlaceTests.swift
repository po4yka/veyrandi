import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryPlaceTests {
    private func draft(_ fixture: NativeEntryFixture, place: NativeRecordPlaceChoice?) -> NativeEntryDraft {
        var value = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        value.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        value.place = place
        return value
    }

    private func prepare(
        _ value: NativeEntryDraft, _ fixture: NativeEntryFixture, _ book: LedgerBook
    ) throws -> NativeEntryPrepared {
        try NativeEntryPreparation.prepare(
            value, amounts: .init(amount: Money("20", currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant)
    }

    private func start(_ fixture: NativeEntryFixture) throws -> LedgerBook {
        try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private func result(_ name: String) throws -> NativeRecordPlaceResult {
        try .init(name: name, location: GeoLocation(latitude: 41.7, longitude: 44.8), address: "Rustaveli 1")
    }

    @Test func aNewPlaceIsAddedInTheSameWriteAsItsRecord() throws {
        let fixture = try NativeEntryFixture()
        let book = try start(fixture)
        let chosen = try result("Central Market")
        let prepared = try prepare(
            draft(fixture, place: .init(name: "Central Market", result: chosen)), fixture, book)
        #expect(book.catalog.places.isEmpty)
        #expect(prepared.command.operations.count == 2)
        try prepared.require(spaceID: fixture.space, operationID: prepared.command.identity.operationID)

        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        let place = try #require(accepted.catalog.places.first)
        #expect(place.name == "Central Market")
        #expect(place.location == chosen.location)
        #expect(place.address == "Rustaveli 1")
        #expect(accepted.events.first?.content.annotations.place?.id == place.id)
    }

    @Test func aTypedNameWithoutAResultHasNoMapPosition() throws {
        let fixture = try NativeEntryFixture()
        let book = try start(fixture)
        let prepared = try prepare(draft(fixture, place: .init(name: "Corner shop")), fixture, book)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.catalog.places.first?.name == "Corner shop")
        #expect(accepted.catalog.places.first?.location == nil)
    }

    @Test func aSavedPlaceAddsNoSecondPlace() throws {
        let fixture = try NativeEntryFixture()
        let first = try prepare(draft(fixture, place: .init(name: "Corner shop")), fixture, try start(fixture))
        let book = try start(fixture).applying(first.command, at: fixture.instant).book
        let place = try #require(book.catalog.places.first)
        let saved = ScopedReference<Place>(spaceID: fixture.space, id: place.id)
        let second = try prepare(draft(fixture, place: .init(name: "Corner shop", saved: saved)), fixture, book)
        #expect(second.command.operations.count == 1)
        let accepted = try book.applying(second.command, at: fixture.instant).book
        #expect(accepted.catalog.places.count == 1)
        #expect(accepted.events.allSatisfy { $0.content.annotations.place == saved })
    }

    @Test func anEditKeepsThePlaceUntilThePersonChangesIt() throws {
        let fixture = try NativeEntryFixture()
        let first = try prepare(draft(fixture, place: .init(name: "Corner shop")), fixture, try start(fixture))
        let book = try start(fixture).applying(first.command, at: fixture.instant).book
        let event = try #require(book.events.first)
        let current = try #require(event.content.annotations.place)

        var edit = try NativeEntryDraft.editing(event, book: book)
        let kept = try prepare(edit, fixture, book)
        #expect(placeOfEvent(kept) == current)

        edit.place = .removed
        let removed = try prepare(edit, fixture, book)
        #expect(placeOfEvent(removed) == nil)
    }

    @Test func anExpenseChangedToATransferLosesItsPlace() throws {
        let fixture = try NativeEntryFixture()
        let first = try prepare(draft(fixture, place: .init(name: "Corner shop")), fixture, try start(fixture))
        let book = try start(fixture).applying(first.command, at: fixture.instant).book
        var edit = try NativeEntryDraft.editing(try #require(book.events.first), book: book)
        edit.kind = .transfer
        edit.destination = .init(spaceID: fixture.space, id: fixture.destinationUnit.id)
        #expect(placeOfEvent(try prepare(edit, fixture, book)) == nil)
    }

    @Test func aFreshReviewKeepsTheChoice() throws {
        let fixture = try NativeEntryFixture()
        let choice = NativeRecordPlaceChoice(name: "Pier Bakery", result: try result("Pier Bakery"))
        let fresh = try draft(fixture, place: choice).startingFreshReview()
        #expect(fresh.place == choice)
    }

    @Test func aTransferSavesNoPlace() throws {
        let fixture = try NativeEntryFixture()
        var value = draft(fixture, place: .init(name: "Corner shop"))
        value.kind = .transfer
        value.destination = .init(spaceID: fixture.space, id: fixture.destinationUnit.id)
        let prepared = try prepare(value, fixture, try start(fixture))
        #expect(prepared.command.operations.count == 1)
        #expect(placeOfEvent(prepared) == nil)
    }

    private func placeOfEvent(_ prepared: NativeEntryPrepared) -> ScopedReference<Place>? {
        for operation in prepared.command.operations {
            if case .event(let event) = operation { return event.content.annotations.place }
        }
        return nil
    }
}
