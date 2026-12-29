import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import Veyrandi

@MainActor
struct RecordExpenseConfirmationTests {
    private struct Fixture {
        let request: NativeAutomationEntryRequest
        let book: LedgerBook
        let day: FinancialDate

        init(currency: Currency, amount: String) throws {
            day = try FinancialDate(year: 2026, month: 12, day: 24)
            let space = SpaceID()
            let setup = NativeAccountSetup()
            let command = try setup.command(
                .init(name: "Cash 24", type: .cash, opening: Money("5", currency: currency), date: day),
                spaceID: space, deviceID: UUID(), instant: Date(timeIntervalSince1970: 0))
            book = try LedgerBook(spaceID: space).applying(command, at: Date(timeIntervalSince1970: 0)).book
            request = NativeAutomationEntryRequest(
                spaceID: space.rawValue, kind: .expense, amountText: amount, currency: currency.code, date: day,
                sourceUnitID: setup.unitID.rawValue, destinationUnitID: nil, categoryID: nil, note: "Taxi 7")
        }

        func catalog(hidden: Bool) -> NativeAutomationCatalog {
            .make(book: book, spaceName: "Home", today: day, upcoming: [], amountsHidden: hidden)
        }

        func confirmation(hidden: Bool, locale: String = "en_US") -> RecordExpenseConfirmation {
            .init(request: request, catalog: catalog(hidden: hidden), localeIdentifier: locale)
        }
    }

    @Test func visibleAmountsOfferSaveWithEveryRecordedValue() throws {
        let fixture = try Fixture(currency: .eur, amount: "12.5")
        let confirmation = fixture.confirmation(hidden: false)
        #expect(confirmation.offersSave)
        #expect(confirmation.amount.contains("12.50"))
        #expect(confirmation.account == "Cash 24" && confirmation.book == "Home" && confirmation.note == "Taxi 7")
        #expect(RecordEntrySave.mayStart(fixture.request, catalog: fixture.catalog(hidden: false)))
    }

    @Test func hiddenAmountsOfferNoSaveAndShowNoDigits() throws {
        let fixture = try Fixture(currency: .eur, amount: "12.5")
        let confirmation = fixture.confirmation(hidden: true)
        #expect(!confirmation.offersSave)
        #expect(!confirmation.amount.contains("12"))
        #expect(confirmation.note == "Taxi •")
    }

    @Test func amountsHiddenAfterTheConfirmationStopTheSave() throws {
        let fixture = try Fixture(currency: .eur, amount: "12.5")
        #expect(!RecordEntrySave.mayStart(fixture.request, catalog: fixture.catalog(hidden: true)))
        #expect(!RecordEntrySave.mayStart(fixture.request, catalog: nil))
    }

    @Test func theAmountKeepsTheMinorUnitsOfItsCurrency() throws {
        let yen = try Fixture(currency: #require(Currency(isoCode: "JPY")), amount: "1000")
        #expect(!yen.confirmation(hidden: false).amount.contains("."))
        let dinar = try Fixture(currency: #require(Currency(isoCode: "KWD")), amount: "1.234")
        #expect(dinar.confirmation(hidden: false).amount.contains("1.234"))
        let euro = try Fixture(currency: .eur, amount: "12.5")
        #expect(euro.confirmation(hidden: false, locale: "ru_RU").amount.contains("12,50"))
    }
}
