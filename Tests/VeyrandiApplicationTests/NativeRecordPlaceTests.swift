import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeRecordPlaceTests {
    private func command(
        _ fixture: NativeRecordFixture, _ event: LedgerEvent, _ book: LedgerBook, name: String,
        saved: ScopedReference<Place>? = nil, result: NativeRecordPlaceResult? = nil
    ) throws -> LedgerCommand? {
        try NativeRecordPlace.prepare(
            name: name, saved: saved, result: result, record: fixture.reference(event), book: book,
            deviceID: fixture.device, operationID: UUID(), at: fixture.later)
    }

    private func applying(
        _ fixture: NativeRecordFixture, _ event: LedgerEvent, _ book: LedgerBook, name: String,
        saved: ScopedReference<Place>? = nil, result: NativeRecordPlaceResult? = nil
    ) throws -> LedgerBook {
        let value = try #require(try command(fixture, event, book, name: name, saved: saved, result: result))
        return try book.applying(value, at: fixture.later).book
    }

    private func result(_ name: String, latitude: Double = 41.7) throws -> NativeRecordPlaceResult {
        try .init(name: name, location: GeoLocation(latitude: latitude, longitude: 44.8), address: "Rustaveli 1")
    }

    @Test func aChosenResultSavesThePlaceAndItsPositionInOneCommand() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let book = try fixture.book([event])
        let value = try #require(try command(fixture, event, book, name: " Cafe ", result: result("Cafe")))
        #expect(value.operations.count == 2)
        let next = try book.applying(value, at: fixture.later).book
        let place = try #require(next.catalog.places.only)
        #expect(place.name == "Cafe")
        #expect(place.address == "Rustaveli 1")
        #expect(try place.location == GeoLocation(latitude: 41.7, longitude: 44.8))
        #expect(try fixture.current(event, in: next).content.annotations.place?.id == place.id)
    }

    @Test func aTypedNameIsAPlaceWithoutAMapPosition() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let next = try applying(fixture, event, fixture.book([event]), name: "Corner shop")
        let place = try #require(next.catalog.places.only)
        #expect(place.name == "Corner shop")
        #expect(place.location == nil)
        #expect(place.address == nil)
    }

    @Test func anEmptyNameRemovesTheLocationAndKeepsTheSavedPlace() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let book = try applying(fixture, event, fixture.book([event]), name: "Cafe")
        let current = try fixture.current(event, in: book)
        let removed = try applying(fixture, current, book, name: "  ")
        #expect(try fixture.current(event, in: removed).content.annotations.place == nil)
        #expect(removed.catalog.places.count == 1)
    }

    @Test func noChangeWritesNothing() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let empty = try fixture.book([event])
        #expect(try command(fixture, event, empty, name: "") == nil)
        let book = try applying(fixture, event, empty, name: "Cafe")
        #expect(try command(fixture, fixture.current(event, in: book), book, name: "Cafe") == nil)
    }

    @Test func oneSavedPlaceWithThatNameIsReused() throws {
        let fixture = try NativeRecordFixture()
        let first = try fixture.event(.expense, "60")
        let second = try fixture.event(.expense, "10")
        let book = try applying(fixture, first, fixture.book([first, second]), name: "Cafe")
        let next = try applying(fixture, second, book, name: "cafe")
        #expect(next.catalog.places.count == 1)
        #expect(
            try fixture.current(second, in: next).content.annotations.place
                == fixture.current(first, in: next).content.annotations.place)
    }

    @Test func aChosenResultAtASavedPositionIsReused() throws {
        let fixture = try NativeRecordFixture()
        let first = try fixture.event(.expense, "60")
        let second = try fixture.event(.expense, "10")
        let book = try applying(fixture, first, fixture.book([first, second]), name: "Cafe", result: result("Cafe"))
        let next = try applying(fixture, second, book, name: "Cafe", result: result("Cafe"))
        #expect(next.catalog.places.count == 1)
    }

    /// A record refers to a place, not to a name.
    @Test func twoPlacesWithOneNameStayApart() throws {
        let fixture = try NativeRecordFixture()
        let first = try fixture.event(.expense, "60")
        let second = try fixture.event(.expense, "10")
        let third = try fixture.event(.expense, "5")
        let seed = try fixture.book([first, second, third])
        var book = try applying(fixture, first, seed, name: "Cafe", result: result("Cafe"))
        book = try applying(fixture, second, book, name: "Cafe", result: result("Cafe", latitude: 42))
        #expect(book.catalog.places.count == 2)
        let firstPlace = try fixture.current(first, in: book).content.annotations.place
        let secondPlace = try fixture.current(second, in: book).content.annotations.place
        #expect(firstPlace != secondPlace)
        // The chosen saved place wins, and retyping the name of the current place keeps it.
        book = try applying(fixture, third, book, name: "Cafe", saved: secondPlace)
        #expect(try fixture.current(third, in: book).content.annotations.place == secondPlace)
        #expect(try command(fixture, fixture.current(second, in: book), book, name: "Cafe") == nil)
    }

    @Test func aSavedChoiceFromTheCurrentBookOnly() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let book = try fixture.book([event])
        #expect(throws: DomainValidationError.self) {
            _ = try command(fixture, event, book, name: "Cafe", saved: .init(spaceID: fixture.space, id: .init()))
        }
    }

    @Test func aRecordCannotReferToAPlaceThatIsNotSaved() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let dangling = try NativeRecordPlaceTestSupport.event(
            event, place: .init(spaceID: fixture.space, id: .init()))
        #expect(throws: DomainValidationError.self) { _ = try fixture.book([dangling]) }
    }

    @Test func aMetadataEditKeepsThePlace() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let book = try applying(fixture, event, fixture.book([event]), name: "Cafe")
        let current = try fixture.current(event, in: book)
        var input = NativeRecordMetadataInput(
            original: current, component: .init(spaceID: fixture.space, id: try #require(current.components.first).id))
        input.note = "Lunch"
        let edited = try NativeRecordMetadataPreparation.prepare(
            input, book: book, deviceID: fixture.device, at: fixture.later)
        let next = try book.applying(edited, at: fixture.later).book
        #expect(try fixture.current(event, in: next).content.annotations.place == current.content.annotations.place)
    }

    @Test func aTransferHasNoLocation() throws {
        let fixture = try NativeRecordFixture()
        #expect(try NativeRecordPlace.canEdit(fixture.event(.expense, "60")))
        #expect(try !NativeRecordPlace.canEdit(fixture.base.transfer()))
    }

    @Test func aRefundKeepsThePlaceOfItsPurchase() throws {
        let fixture = try NativeRecordFixture()
        let purchase = try fixture.event(.expense, "60")
        let book = try applying(fixture, purchase, fixture.book([purchase]), name: "Cafe")
        let current = try fixture.current(purchase, in: book)
        let refund = try NativePurchaseRefund.prepare(
            of: current, amount: fixture.eur("10"), on: fixture.day, read: fixture.base.read(book),
            stamp: (fixture.device, fixture.later))
        let next = try book.applying(refund, at: fixture.later).book
        let linked = try #require(next.linkedRecords(of: purchase.id).first)
        #expect(linked.content.annotations.place == current.content.annotations.place)
        #expect(linked.content.annotations.place != nil)
    }

    @Test func correctingADepositReturnKeepsItsPlace() throws {
        let fixture = try NativeRecordFixture()
        let deposit = try fixture.event(.depositExposure, "200")
        let seed = try fixture.book([deposit])
        let settled = try seed.applying(
            NativeDeposit.prepare(
                .returned, of: deposit, amount: fixture.eur("50"), on: fixture.day, book: seed,
                stamp: (fixture.device, fixture.later), operationID: UUID()),
            at: fixture.later
        ).book
        let settlement = try #require(settled.linkedRecords(of: deposit.id).first)
        let placed = try applying(fixture, settlement, settled, name: "Landlord")
        let current = try fixture.current(settlement, in: placed)
        let instant = fixture.later.addingTimeInterval(5)
        let edited = try placed.applying(
            NativeDeposit.prepare(
                .returned, of: fixture.current(deposit, in: placed), amount: fixture.eur("70"), on: fixture.day,
                book: placed, stamp: (fixture.device, instant), operationID: UUID(), replacing: current),
            at: instant
        ).book
        let value = try fixture.current(settlement, in: edited).content.annotations.place
        #expect(value == current.content.annotations.place)
        #expect(value != nil)
    }

    /// A restore to another space keeps the place and the link of its record.
    @Test func aPlaceSurvivesARestore() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let book = try applying(fixture, event, fixture.book([event]), name: "Cafe", result: result("Cafe"))
        let restored = try LedgerRestore.rebuild(book, destination: SpaceID()).book
        let place = try #require(restored.catalog.places.only)
        #expect(place.metadata.spaceID == restored.spaceID)
        #expect(place.location != nil)
        let link = try #require(restored.events.first?.content.annotations.place)
        #expect(link.id == place.id)
        #expect(link.spaceID == restored.spaceID)
    }
}

extension Array {
    fileprivate var only: Element? { count == 1 ? first : nil }
}

private enum NativeRecordPlaceTestSupport {
    static func event(_ event: LedgerEvent, place: ScopedReference<Place>) throws -> LedgerEvent {
        let content = event.content
        return try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: .init(
                components: content.components, movements: content.movements,
                classifications: content.classifications, tagLinks: content.tagLinks,
                annotations: .init(place: place)))
    }
}
