import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Native account setup commands")
struct NativeAccountSetupTests {
    @Test("Opening is an anchor and retry creates no second account")
    func setupReplay() throws {
        let space = SpaceID(), device = UUID(), identity = NativeAccountSetup()
        let instant = Date(timeIntervalSince1970: 1_000)
        let day = try FinancialDate(year: 2026, month: 10, day: 13)
        let terms = NativeAccountTerms(
            name: "Synthetic reserve", type: .bank, opening: try Money("1000", currency: .eur), date: day)
        let command = try identity.command(terms, spaceID: space, deviceID: device, instant: instant)
        let first = try LedgerBook(spaceID: space).applying(command, at: instant)
        let replay = try first.book.applying(command, at: instant.addingTimeInterval(20))
        #expect(replay.replayed)
        #expect(replay.book == first.book)
        #expect(first.book.accounts.count == 1)
        #expect(first.book.units.count == 1)
        #expect(first.book.openings.count == 1)
        #expect(first.book.events.isEmpty)
        let expected = BalanceBasis.anchored(try Money("1000", currency: .eur))
        #expect(
            try first.book.balance(for: .init(spaceID: space, id: identity.unitID), asOf: day).basis
                == expected)
    }

    @Test("Zero and negative opening values are preserved", arguments: ["0", "-25"])
    func signedOpening(_ amount: String) throws {
        let space = SpaceID(), instant = Date(timeIntervalSince1970: 1_000), identity = NativeAccountSetup()
        let day = try FinancialDate(year: 2026, month: 10, day: 13)
        let terms = NativeAccountTerms(
            name: "Synthetic", type: .cash, opening: try Money(amount, currency: .eur), date: day)
        let command = try identity.command(terms, spaceID: space, deviceID: UUID(), instant: instant)
        let accepted = try LedgerBook(spaceID: space).applying(command, at: instant)
        #expect(accepted.book.openings[0].amount == terms.opening)
        #expect(accepted.book.events.isEmpty)
    }
}
