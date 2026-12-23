import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

extension NativeImportReadingRulesTests {
    @Test func frenchColumnNamesAreRead() {
        let headers = ["Date d’opération", "Libellé", "Bénéficiaire", "Montant", "Devise", "Catégorie"]
        #expect(
            NativeImportSettings.guessColumns(headers) == [
                .date: headers[0], .note: headers[1], .payee: headers[2], .amount: headers[3], .currency: headers[4],
                .category: headers[5],
            ])
    }

    @Test("Spanish column names, account types, and repeat words are known")
    func spanishImportWords() {
        #expect(NativeTableHeaders.nameDate(["Fecha de operación", "Monto"]))
        let amount = NativeTableHeaders.words.first { $0.0 == .amount }?.1 ?? []
        #expect(amount.contains(NativeImportValues.key("Importe")))
        #expect(NativeImportAccountTypes.type("Tarjeta de crédito") == .credit)
        #expect(NativeImportRepeat(word: "Mensual") == .monthly)
        #expect(NativeImportRepeat(word: "cada año") == .yearly)
    }

    @Test func portugueseHeadersAreGuessed() throws {
        let data = Data("Data;Valor;Descrição;Categoria;Conta;Favorecido\n01/10/2026;-12,50;a;b;c;d\n".utf8)
        let columns = NativeImportSettings.suggested(for: try NativeImportFile.open(data, fileName: "a.csv"))
            .columns
        #expect(columns[.date] == "Data")
        #expect(columns[.amount] == "Valor")
        #expect(columns[.note] == "Descrição")
        #expect(columns[.category] == "Categoria")
        #expect(columns[.account] == "Conta")
        #expect(columns[.payee] == "Favorecido")
    }
}

@Suite("Native bank import of Chinese files")
struct NativeImportChineseTests {
    @Test(arguments: ["2026年5月3日", "民國115年5月3日", "115/05/03", "２０２６／０５／０３"])
    func dates(text: String) throws {
        #expect(
            NativeImportValues.date(text, format: "yyyy/MM/dd") == (try FinancialDate(year: 2026, month: 5, day: 3)))
    }

    @Test(arguments: ["-1,200元", "－1,200 元"])
    func amounts(text: String) throws {
        #expect(try NativeImportValues.amount(text, decimalSeparator: ".") == ExactDecimal("-1200"))
    }

    @Test(arguments: ["NT$1,200", "HK$1,200"])
    func aMarkedCurrencyIsNotDroppedInSilence(text: String) {
        #expect(throws: (any Error).self) { try NativeImportValues.amount(text, decimalSeparator: ".") }
    }

    @Test func columnAndRepeatWords() {
        #expect(NativeTableHeaders.nameDate(["交易日期", "金額"]))
        #expect(NativeImportAccountTypes.type("信用卡") == .credit)
    }
}

@Suite("Native bank import columns and marks across languages")
struct NativeImportMergedRuleTests {
    @Test(arguments: [
        ["Buchungstag", "Valutadatum", "Buchungstext", "Betrag", "Waehrung"],
        ["Data operazione", "Data valuta", "Descrizione", "Importo"],
        ["Date", "Date de valeur", "Libellé", "Débit", "Crédit"],
        ["Fecha", "Fecha valor", "Concepto"],
    ])
    func aValueDateIsNotAnAmountOrACurrency(headers: [String]) {
        let columns = NativeImportSettings.guessColumns(headers)
        #expect(columns[.currency] == nil)
        #expect(columns[.amount] != headers[1])
    }

    @Test func aGermanValueDateDoesNotTakeTheCurrency() {
        let headers = ["Buchungstag", "Valuta", "Verwendungszweck", "Betrag"]
        #expect(NativeImportSettings.guessColumns(headers)[.currency] == nil)
        #expect(NativeImportSettings.guessColumns(headers + ["Währung"])[.currency] == "Währung")
    }

    @Test func aShortWordMatchesAWholeWordOnly() {
        let columns = NativeImportSettings.guessColumns(["Journal", "Contact", "Nominal", "Group"])
        #expect(columns[.date] == nil && columns[.account] == nil && columns[.payee] == nil)
        #expect(NativeImportSettings.guessColumns(["Data Lançamento"])[.date] == "Data Lançamento")
    }

    @Test(arguments: [["利用日", "利用店名", "利用金額（円）"], ["交易日期", "摘要", "金額(新臺幣)"]])
    func aUnitAfterAnEastAsianHeadingIsAllowed(headers: [String]) {
        #expect(NativeImportSettings.guessColumns(headers)[.amount] == headers[2])
    }

    @Test func formatsThatReadTheSameDatesAreNotAmbiguous() throws {
        let data = Data("Date,Amount\n2026年3月5日,-5\n".utf8)
        let settings = NativeImportSettings.suggested(for: try NativeImportFile.open(data, fileName: "a.csv"))
        #expect(settings.ambiguousDateFormats.isEmpty)
    }

    @Test func fullwidthParenthesesAreANegativeAmount() throws {
        #expect(try NativeImportValues.amount("（1,200.00）", decimalSeparator: ".") == ExactDecimal("-1200"))
    }

    @Test func aYenOrYuanMarkFitsItsOwnCurrencyOnly() throws {
        let context = try NativeImportEvaluationTests.context()
        let text = "Date,Amount,Currency,Account\n2026-10-01,-¥5,USD,A\n2026-10-02,-¥5,CNY,B\n2026-10-03,-5元,TWD,C\n"
        let file = try NativeImportFile.open(Data(text.utf8), fileName: "a.csv")
        let preview = NativeImportEvaluation.evaluate(file, settings: .suggested(for: file), book: context.book)
        #expect(preview.rows.map(\.state) == [.failed([.currency]), .ready, .ready])
    }

    @Test func aChineseMarkerKeepsTheOtherCharacterSets() throws {
        let data = try #require("日期,金额\n".data(using: NativeTextEncoding.gb18030.encoding))
        let choices = NativeTextEncoding.choices(for: data)
        #expect(choices.first == .gb18030)
        #expect(choices.contains(.windows1251))
    }
}
