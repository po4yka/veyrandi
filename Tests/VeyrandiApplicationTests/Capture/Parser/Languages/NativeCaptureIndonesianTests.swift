import Testing
import VeyrandiApplication
import VeyrandiCore

private func parsed(_ text: String, categories: [String] = []) throws -> NativeCaptureItem {
    let input = try NativeCaptureInput(
        source: .text, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: "id_ID",
        categoryNames: categories)
    return try #require(NativeCaptureParser.parse(input).items.first)
}

struct NativeCaptureIndonesianTests {
    @Test(arguments: [
        ("kopi Rp50.000 hari ini", 9, 24), ("kopi Rp 50.000,00 tadi pagi", 9, 24), ("kopi 50rb kemarin", 9, 23),
        ("kopi 50 ribu tadi malam", 9, 23), ("kopi 50.000 rupiah kemarin dulu", 9, 22), ("Rp.50.000 kopi LUSA", 9, 26),
        ("kopi 50k besok", 9, 25), ("beli kopi IDR 50.000 3 Mei 2026", 5, 3),
        ("kopi Rp50 ribu 3 Agustus 2026", 8, 3), ("kopi Rp50.000,- 3 Des 2026", 12, 3),
        ("kopi Rp50.000 3 Agt 2026", 8, 3),
    ])
    func indonesianDatesAndRupiahForms(text: String, month: Int, day: Int) throws {
        let item = try parsed(text)
        #expect(item.amount == (try ExactDecimal("50000")))
        #expect(item.date == (try FinancialDate(year: 2026, month: month, day: day)))
        #expect(item.name == "kopi")
    }

    @Test(arguments: [("1,5 jt", "1500000"), ("Rp1,5 juta", "1500000"), ("2 miliar", "2000000000")])
    func indonesianLargeAmounts(text: String, amount: String) throws {
        #expect(try parsed("sewa " + text).amount == (try ExactDecimal(amount)))
    }

    @Test func currencyRepeatIncomeAndJoiners() throws {
        #expect(try parsed("kopi Rp50.000").currencyCode == "IDR")
        #expect(try parsed("internet 300rb tiap bulan").repeatRule == .monthly)
        #expect(try parsed("Gajian 5 juta").kind == .income)
        let input = try NativeCaptureInput(
            source: .text, text: "kopi 20rb dan roti 15rb", today: FinancialDate(year: 2026, month: 9, day: 24),
            localeIdentifier: "id_ID")
        #expect(NativeCaptureParser.parse(input).items.map(\.name) == ["kopi", "roti"])
    }
}
