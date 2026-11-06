import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

struct NativeRecordPlaceArchiveTests {
    private func book(_ place: Place, _ fixture: NativeLedgerFixture) throws -> LedgerBook {
        try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
            .applying(fixture.command("place", [.place(place)]), at: fixture.instant).book
    }

    /// The name, the map position and the address stay in the stored format, also with no position.
    @Test(arguments: [true, false]) func aPlaceSurvivesTheStoredFormat(positioned: Bool) throws {
        let fixture = try NativeLedgerFixture()
        let place = try Place(
            metadata: RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant), name: "Cafe",
            location: positioned ? GeoLocation(latitude: 41.7, longitude: 44.8, accuracyMeters: 12) : nil,
            address: positioned ? "Rustaveli 1" : nil)
        let book = try book(place, fixture)
        let decoded = try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: fixture.space)
        #expect(decoded == book)
        #expect(decoded.catalog.places.first?.location == book.catalog.places.first?.location)
    }
}
