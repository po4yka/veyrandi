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

    @Test(arguments: [
        ("日付,摘要,出金,入金\n2026-10-01,昼食,1200,\n", ImportExpenseSign.negative),
        ("利用日,利用店名,利用金額（円）\n2026-10-01,店,1200\n2026-10-02,店,-300\n", .positive),
        ("거래일자,적요,출금액,입금액\n2026-10-01,점심,1200,\n", .negative),
        ("거래일자,적요,출금액(원)\n2026-10-01,점심,1200\n", .positive),
        ("거래일자,적요,출금액\n2026-10-01,점심,-1200\n", .negative),
        ("利用日,利用店名,利用金額\n2026-10-01,店,-1200\n2026-10-02,店,-800\n2026-10-03,店,300\n", .negative),
        ("日付,摘要,金額\n2026-10-01,昼食,1200\n", .negative),
    ])
    func aWithdrawalOrChargeColumnHoldsExpenses(text: String, sign: ImportExpenseSign) throws {
        let file = try NativeImportFile.open(Data(text.utf8), fileName: "a.csv")
        #expect(NativeImportSettings.suggested(for: file).expenseSign == sign)
    }

    @Test(arguments: [
        ("Data", "Obciążenia", "Uznania"), ("Ngày", "Ghi nợ", "Ghi có"), ("तारीख", "निकासी", "जमा"),
        ("Txn Date", "Withdrawal Amt.", "Deposit Amt."), ("วันที่", "ถอนเงิน", "ฝากเงิน"), ("التاريخ", "مدين", "دائن"),
        ("거래일자", "출금액(원)", "입금액(원)"), ("日付", "出金", "入金"), ("Tanggal", "Debet", "Kredit"),
    ])
    func separateColumnsBecomeOneSignedAmount(date: String, spent: String, received: String) throws {
        let text = "\(date),\(spent),\(received)\n2026-10-01,1200,\n2026-10-02,0.00,300\n2026-10-03,-50,\n"
        let file = try NativeImportFile.open(Data(text.utf8), fileName: "a.csv")
        let settings = NativeImportSettings.suggested(for: file)
        let amount = try #require(settings.columns[.amount])
        #expect(amount == "\(spent) / \(received)")
        #expect(settings.expenseSign == .negative)
        #expect(file.table.sheets[0].column(amount) == ["-1200", "300", "-50"])
    }

    @Test(arguments: [
        "Date,Amount,Debit,Credit\n2026-05-03,500.00,6010,1000\n", "Date,Amount,Debit / Credit\n2026-05-03,500.00,D\n",
        "Date,Transaction Amount,Debit,Credit\n2026-05-03,500.00,6010,1000\n",
    ])
    func anAmountColumnStaysBesideAccountCodesOrMarks(text: String) throws {
        let file = try NativeImportFile.open(Data(text.utf8), fileName: "a.csv")
        #expect(NativeImportSettings.suggested(for: file).columns[.amount]?.hasSuffix("Amount") == true)
    }

    @Test func aMarkedWithdrawalGetsOneMinusSign() {
        let rows = [["+100.00", ""], ["100,00 DB", ""], ["(5.00)", ""]]
        let signed = NativeTableHeaders.normalized(rows, headers: ["Debit", "Credit"]).1
        #expect(signed.map(\.last) == ["-100.00", "-100,00", "(5.00)"])
    }

    @Test(arguments: [
        (" 1200", "-1200"), ("₹ 1,200.00", "-1200"), ("Rs. 1,200", "-1200"), ("¥ 1200", "-1200"),
        ("฿ 1,200", "-1200"), ("0.50", "-0.5"),
    ])
    func aWithdrawalWithASpaceOrACurrencyMarkIsRead(cell: String, value: String) throws {
        let row = try #require(NativeTableHeaders.normalized([[cell, ""]], headers: ["Debit", "Credit"]).1.first)
        let read = try NativeImportValues.amount(#require(row.last), decimalSeparator: ".")
        #expect(try read == ExactDecimal(value))
    }

    @Test func aRowWithBothAWithdrawalAndADepositHasNoJoinedAmount() {
        let signed = NativeTableHeaders.normalized([["100", "40"]], headers: ["Debit", "Credit"]).1
        #expect(signed.map(\.last) == [""])
    }

    @Test func dashedDatesProposeTheirOwnFormatAndTheOtherOrder() {
        #expect(NativeImportValues.dateFormats(for: ["03-05-2026"]).prefix(2) == ["dd-MM-yyyy", "MM-dd-yyyy"])
        #expect(NativeImportValues.dateFormats(for: ["13/09/2026"]).first == "dd/MM/yyyy")
    }

    @Test func aWalletRowWithAnExtraCellKeepsItsCurrency() throws {
        let text = "交易时间,收/支,金额(元),支付方式\n2026-01-02,支出,¥88.00,零钱,\n"
        let sheet = try #require(try NativeDelimitedReader.read(Data(text.utf8), name: "w.csv").sheets.first)
        #expect(sheet.rows.first?.last == "CNY")
    }

    @Test func aWalletWorkbookTakesTheDirectionOfEachRow() throws {
        let rows = [["交易时间", "收/支", "金额(元)"], ["2026-01-02", "支出", "¥88.00"], ["2026-01-03", "收入", "¥5.00"]]
        let cells = rows.enumerated().map { row, texts in
            (row, Dictionary(uniqueKeysWithValues: texts.enumerated().map { ($0, NativeWorkbookCell.text($1)) }))
        }
        var budget = 100
        let sheet = NativeWorkbookGrid.sheet(
            name: "w", cells: Dictionary(uniqueKeysWithValues: cells), base1904: false, budget: &budget)
        #expect(sheet?.rows.map { [$0[2], $0[3]] } == [["-88.00", "CNY"], ["5.00", "CNY"]])
    }

    @Test func aYenWordDoesNotFitTheYuan() throws {
        #expect(!NativeImportValues.marksFit("1000円", currency: try #require(Currency(isoCode: "CNY"))))
        #expect(NativeImportValues.marksFit("1000円", currency: try #require(Currency(isoCode: "JPY"))))
    }

    @Test func aChineseMarkerKeepsTheOtherCharacterSets() throws {
        let data = try #require("日期,金额\n".data(using: NativeTextEncoding.gb18030.encoding))
        let choices = NativeTextEncoding.choices(for: data)
        #expect(choices.first == .gb18030)
        #expect(choices.contains(.windows1251))
    }
}
