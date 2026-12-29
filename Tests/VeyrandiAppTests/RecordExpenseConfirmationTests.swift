import Foundation
import SwiftUI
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

    @Test func everyValueFitsTheSnippetAtTheLargestTextSize() throws {
        let fixture = try Fixture(currency: .eur, amount: "1234.56")
        let made = fixture.catalog(hidden: false)
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(made)) as? [String: Any])
        let category = UUID()
        var items = try #require(json["items"] as? [Any])
        let long = NativeAutomationCatalog.Item(
            kind: .category, id: category.uuidString, name: "Kitchen renovation and household repairs",
            permitsExpense: true)
        items.append(try JSONSerialization.jsonObject(with: JSONEncoder().encode(long)))
        json["items"] = items
        let catalog = try JSONDecoder().decode(
            NativeAutomationCatalog.self, from: JSONSerialization.data(withJSONObject: json))
        let request = NativeAutomationEntryRequest(
            spaceID: fixture.request.spaceID, kind: .expense, amountText: "1234.56", currency: "EUR",
            date: fixture.day, sourceUnitID: UUID(), destinationUnitID: nil, categoryID: category,
            note: "Dinner with the whole team after the quarterly planning meeting in the old town")
        let confirmation = RecordExpenseConfirmation(
            request: request, catalog: catalog, localeIdentifier: "en_US",
            accountName: "Everyday spending account with a long name")
        #expect(confirmation.category == "Kitchen renovation and household repairs")
        let renderer = ImageRenderer(
            content: RecordExpenseConfirmationContent(confirmation: confirmation)
                .environment(\.dynamicTypeSize, .accessibility5))
        renderer.proposedSize = ProposedViewSize(width: 360, height: nil)
        let height = try #require(renderer.uiImage?.size.height)
        #expect(height <= RecordExpenseConfirmationView.height, "Height \(height) exceeds the snippet limit.")
    }
}
