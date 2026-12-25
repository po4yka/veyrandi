import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations

@Suite("Average pay by country")
struct NativeAveragePayTests {
    @Test("The bundled table has 41 OECD countries and Georgia, each in the country list")
    func bundled() throws {
        let table = try NativeAveragePayTable.bundled()
        let lives = try NativeLifeTables.bundled(decoding: NativeEurostatMortality.release)
        #expect(table.countries.count == 42)
        #expect(table.countries.filter { $0.value.source == .geostat }.map(\.key) == ["GE"])
        #expect(Set(table.countries.keys).isSubset(of: Set(lives.tables.map(\.country))))
        #expect(table.countries["CY"] == nil)
    }

    @Test(
        "A value keeps the currency, the whole amount, and the year of its source",
        arguments: [("GB", "46511", "GBP"), ("JP", "5185703", "JPY"), ("GE", "2165", "GEL")])
    func published(country: String, amount: String, currency: String) throws {
        let pay = try #require(try NativeAveragePayTable.bundled().countries[country])
        #expect(pay.money == (try Money(amount, currency: Currency(code: currency))))
        #expect(pay.year == 2025)
    }

    @Test("A value is old when its year is more than three years before the current year")
    func old() throws {
        let pay = try #require(try NativeAveragePayTable.bundled().countries["CL"])
        #expect(pay.year == 2023)
        #expect(!pay.isOld(in: 2026))
        #expect(pay.isOld(in: 2027))
    }

    @Test(
        "A row with no positive amount, an unknown currency, or an unknown source is refused",
        arguments: [
            #"{"amount":0,"currency":"EUR","source":"oecd","year":2025}"#,
            #"{"amount":10,"currency":"XXQ","source":"oecd","year":2025}"#,
            #"{"amount":10,"currency":"EUR","source":"ilo","year":2025}"#,
        ])
    func refused(row: String) {
        #expect(throws: (any Error).self) { try JSONDecoder().decode(NativeAveragePay.self, from: Data(row.utf8)) }
    }
}
