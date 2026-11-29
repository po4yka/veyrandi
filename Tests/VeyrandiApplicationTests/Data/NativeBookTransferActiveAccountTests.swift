import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBookTransferActiveAccountTests {
    @Test func anActiveUnitIsAcceptedAndAnUnknownUnitIsNot() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(book)
        let expected = try NativeBookTransfer.Account(read: read, unit: fixture.sourceUnit, authority: nil)
        let found = try #require(
            NativeBookTransfer.Account.ifActive(read: read, unit: fixture.sourceUnit, authority: nil))
        #expect(found.unit == expected.unit)
        #expect(found.authority == nil)
        let other = try NativeEntryFixture()
        #expect(NativeBookTransfer.Account.ifActive(read: read, unit: other.sourceUnit, authority: nil) == nil)
    }
}
