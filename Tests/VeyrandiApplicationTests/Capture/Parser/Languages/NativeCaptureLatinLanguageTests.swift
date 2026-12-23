import Testing
import VeyrandiApplication
import VeyrandiCore

private func day(_ month: Int = 9, _ day: Int = 24) throws -> FinancialDate {
    try FinancialDate(year: 2026, month: month, day: day)
}

private func input(
    _ text: String, _ source: NativeCaptureSource = .text, categories: [String] = [], locale: String = "en_US"
) throws -> NativeCaptureInput {
    try NativeCaptureInput(
        source: source, text: text, today: day(), localeIdentifier: locale, categoryNames: categories)
}

private func decimal(_ text: String) throws -> ExactDecimal { try ExactDecimal(text) }

struct NativeCaptureLatinLanguageTests {
    @Test func spanishDatesAmountsAndRepeatsAreRead() throws {
        func item(_ text: String, locale: String = "es_MX") throws -> NativeCaptureItem {
            try #require(NativeCaptureParser.parse(try input(text, locale: locale)).items.first)
        }
        let past = try item("gasté 50 pesos en taxi anteayer")
        #expect(past.date == (try day(9, 22)))
        #expect(past.currencyCode == "MXN")
        #expect(past.name == "taxi")
        #expect(try item("taxi $90 pasado mañana").date == (try day(9, 26)))
        #expect(try item("taxi $90 mañana").date == (try day(9, 25)))
        #expect(try item("café 40 por la mañana").date == (try day()))
        #expect(try item("cena 300 15 de marzo de 2026").date == (try day(3, 15)))
        #expect(try item("taxi $90").currencyCode == "MXN")
        #expect(try item("taxi $90", locale: "es_US").currencyCode == "USD")
        #expect(try item("taxi 90 pesos", locale: "es_PE").currencyCode == NativeCaptureParser.unknownCurrencyCode)
        #expect(try item("mercado S/ 50", locale: "es_PE").currencyCode == "PEN")
        #expect(try item("renta 1.234,50 cada mes", locale: "es_AR").amount == (try decimal("1234.50")))
        #expect(try item("renta 700 cada mes").repeatRule == .monthly)
        #expect(try item("sueldo 900").kind == .income)
    }

    @Test func frenchSentencesGiveAmountsDatesAndNames() throws {
        let text = "café 4,50 € avant-hier et taxi 1\u{202F}234,00 euros le 1er septembre 2026"
        let items = NativeCaptureParser.parse(try input(text, locale: "fr_FR")).items
        #expect(items.map(\.amount) == [try decimal("4.50"), try decimal("1234.00")])
        #expect(items.map(\.currencyCode) == ["EUR", "EUR"])
        #expect(items.map(\.date) == [try day(9, 22), try day(9, 1)])
        #expect(items.first?.name == "café")
    }

    @Test func aFrenchPercentWithASpaceIsNotAnAmount() throws {
        let text = "Boulangerie\nTVA 5,5 %\nTotal : 12,50 €\n03/09/2026"
        let item = try #require(
            NativeCaptureParser.parse(try input(text, .receipt, locale: "fr_FR")).items.first)
        #expect(item.amount == (try decimal("12.50")))
        #expect(item.date == (try day(9, 3)))
        #expect(item.issues.isEmpty)
    }

    @Test func italianSentenceReadsDecimalCommaYesterdayAndRepeat() throws {
        let result = NativeCaptureParser.parse(try input("caffè 4,50 e pranzo 12 ieri", locale: "it_IT"))
        #expect(result.items.map(\.name) == ["caffè", "pranzo"])
        #expect(try result.items.map(\.amount) == [decimal("4.50"), decimal("12")])
        #expect(result.items[1].date == (try FinancialDate(year: 2026, month: 9, day: 23)))
        let past = try #require(NativeCaptureParser.parse(try input("taxi 9 l’altro ieri")).items.first)
        #expect(past.date == (try day(9, 22)))
        let rent = try #require(NativeCaptureParser.parse(try input("affitto 500 ogni mese")).items.first)
        #expect(rent.repeatRule == .monthly)
        #expect(rent.name == "affitto")
    }

    @Test func italianReceiptReadsTotalAndMonthName() throws {
        let text = "Alimentari Rossi\n12 ottobre 2026\nCaffè 2,40\nTOTALE 3,29 €"
        let item = try #require(NativeCaptureParser.parse(try input(text, .receipt)).items.first)
        #expect(item.amount == (try decimal("3.29")))
        #expect(item.currencyCode == "EUR")
        #expect(item.date == (try FinancialDate(year: 2026, month: 10, day: 12)))
        #expect(item.name == "Alimentari Rossi")
    }

    @Test func portugueseSentenceReadsDecimalCommaRealsAndRelativeDays() throws {
        let result = NativeCaptureParser.parse(
            try input("café 4,50 e almoço R$ 12 ontem, táxi 30 reais anteontem", locale: "pt_BR"))
        #expect(result.items.map(\.name) == ["café", "almoço", "táxi"])
        #expect(try result.items.map(\.amount) == [decimal("4.50"), decimal("12"), decimal("30")])
        #expect(result.items.map(\.currencyCode) == [nil, "BRL", "BRL"])
        #expect(try result.items.map(\.date) == [day(), day(9, 23), day(9, 22)])
    }

    @Test(arguments: [
        ("aluguel 700 todo mês", NativeCaptureRepeat.monthly), ("academia 30 semanalmente", .weekly),
        ("seguro 400 por ano", .yearly),
    ])
    func portugueseRepeatWordsBecomeARule(text: String, rule: NativeCaptureRepeat) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text, locale: "pt_BR")).items.first)
        #expect(item.repeatRule == rule)
        #expect(item.name == String(text.prefix { $0 != " " }))
    }

    @Test func portugueseWrittenDateAndGroupedSalaryAreRead() throws {
        let item = try #require(
            NativeCaptureParser.parse(try input("salário R$2.400,00 em 12 de março de 2026", locale: "pt_BR"))
                .items.first)
        #expect(item.kind == .income)
        #expect(item.amount == (try decimal("2400.00")))
        #expect(item.currencyCode == "BRL")
        #expect(item.date == (try day(3, 12)))
    }
}
