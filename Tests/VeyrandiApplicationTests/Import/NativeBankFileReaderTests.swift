import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native bank file readers")
struct NativeBankFileReaderTests {
    @Test("A tab file keeps quoted delimiters, doubled quotes, and line breaks")
    func tabSeparated() throws {
        let text =
            "Date\tAmount\tNote\n2026-10-01\t-12.50\t\"Coffee\tand \"\"cake\"\"\"\n2026-10-02\t300\t\"two\nlines\"\n"
        let table = try NativeBankFileReader.read(Data(text.utf8), fileName: "Bank-export.tsv")
        let sheet = try #require(table.sheets.first)
        #expect(table.format == .delimited)
        #expect(sheet.headers == ["Date", "Amount", "Note"])
        #expect(
            sheet.rows == [["2026-10-01", "-12.50", "Coffee\tand \"cake\""], ["2026-10-02", "300", "two\nlines"]])
        #expect(sheet.rowIDs == ["row 1", "row 2"])
    }

    @Test("A semicolon file with a byte order mark and a blank header cell")
    func semicolonFile() throws {
        let text = "\u{FEFF}Datum;Betrag;\n01.10.2026;-1.234,56;x\n"
        let sheet = try #require(try NativeBankFileReader.read(Data(text.utf8), fileName: "konto.csv").sheets.first)
        #expect(sheet.headers == ["Datum", "Betrag", "Column 3"])
        #expect(sheet.rows == [["01.10.2026", "-1.234,56", "x"]])
    }

    @Test("Unsupported and empty files fail with their own reason")
    func failures() {
        #expect(throws: NativeBankFileError.unsupportedFormat) {
            try NativeBankFileReader.read(Data("x".utf8), fileName: "notes.pdf")
        }
        #expect(throws: NativeBankFileError.empty) { try NativeBankFileReader.read(Data(), fileName: "a.csv") }
        for prose in ["Dear customer\nThank you for your visit\n", "Hello, friend\nMilk, eggs, bread\nSee you\n"] {
            #expect(throws: NativeBankFileError.notATable) {
                try NativeBankFileReader.read(Data(prose.utf8), fileName: "notes.txt")
            }
        }
        #expect(throws: NativeBankFileError.noTransactions) {
            try NativeBankFileReader.read(Data("<OFX><BANKMSGSRSV1></BANKMSGSRSV1></OFX>".utf8), fileName: "s.qfx")
        }
        #expect(throws: NativeBankFileError.noRecords) {
            try NativeBankFileReader.read(Data("!Type:Bank\n".utf8), fileName: "h.qif")
        }
    }

    @Test("An SGML statement with one account has no Account column and keeps FITID")
    func ofxSingle() throws {
        let text = """
            OFXHEADER:100
            DATA:OFXSGML

            <OFX><BANKMSGSRSV1><STMTTRNRS><STMTRS><CURDEF>EUR
            <BANKACCTFROM><BANKID>1<ACCTID>99887766<ACCTTYPE>CHECKING</BANKACCTFROM>
            <BANKTRANLIST>
            <STMTTRN><TRNTYPE>DEBIT<DTPOSTED>20261005120000[+4:GET]<TRNAMT>-25,10<FITID>A1
            <NAME>Corner &amp; Co<MEMO>Lunch
            </STMTTRN>
            <STMTTRN><TRNTYPE>CREDIT<DTPOSTED>20261006<TRNAMT>1500.00<FITID>A2<NAME>Salary
            <CURRENCY><CURRATE>1.0<CURSYM>USD</CURRENCY></STMTTRN>
            </BANKTRANLIST></STMTRS></STMTTRNRS></BANKMSGSRSV1></OFX>
            """
        let table = try NativeBankFileReader.read(Data(text.utf8), fileName: "Statement.qfx")
        let sheet = try #require(table.sheets.first)
        #expect(sheet.headers == ["Date", "Amount", "Currency", "Payee", "Memo", "Type"])
        #expect(sheet.rows[0] == ["2026-10-05", "-25.10", "EUR", "Corner & Co", "Lunch", "DEBIT"])
        #expect(sheet.rows[1] == ["2026-10-06", "1500.00", "USD", "Salary", "", "CREDIT"])
        #expect(sheet.rowIDs == ["A1", "A2"])
        #expect(table.hints.expenseSign == .negative)
        #expect(table.hints.fieldColumns[.account] == nil)
        #expect(!sheet.rows.flatMap { $0 }.contains("99887766"))
    }

    @Test("An XML file with a bank and a card statement gets synthetic account names")
    func ofxMany() throws {
        let text = """
            <?xml version="1.0"?><OFX>
            <STMTRS><CURDEF>GEL</CURDEF><BANKACCTFROM><ACCTID>111</ACCTID><ACCTTYPE>SAVINGS</ACCTTYPE></BANKACCTFROM>
            <BANKTRANLIST><STMTTRN><DTPOSTED>20261001</DTPOSTED><TRNAMT>10</TRNAMT><FITID>1</FITID></STMTTRN>
            </BANKTRANLIST></STMTRS>
            <CCSTMTRS><CURDEF>EUR</CURDEF><CCACCTFROM><ACCTID>222</ACCTID></CCACCTFROM>
            <BANKTRANLIST><STMTTRN><DTPOSTED>20261002</DTPOSTED><TRNAMT>-4</TRNAMT><FITID>1</FITID></STMTTRN>
            </BANKTRANLIST></CCSTMTRS></OFX>
            """
        let table = try NativeBankFileReader.read(Data(text.utf8), fileName: "Statement.ofx")
        let sheet = try #require(table.sheets.first)
        #expect(sheet.column("Account") == ["Savings 1", "Card 2"])
        #expect(sheet.column("Account type") == ["savings", "credit"])
        #expect(sheet.column("Currency") == ["GEL", "EUR"])
        #expect(sheet.rowIDs == ["Savings 1#1", "Card 2#1"])
        #expect(table.hints.fieldColumns[.account] == "Account")
    }

    @Test("QIF splits, transfers, and two account blocks")
    func qif() throws {
        let text = """
            !Account
            NEveryday
            TBank
            ^
            !Type:Bank
            D10/5'26
            T-1,234.50
            PMarket
            LFood:Groceries
            ^
            D10/6'26
            T-40.00
            L[Savings]
            ^
            !Account
            NTravel card
            TCCard
            ^
            !Type:CCard
            D10/25/2026
            T-30.00
            PHotel
            SLodging
            $-20.00
            STravel:Taxi
            ETo airport
            $-10.00
            ^
            """
        let table = try NativeBankFileReader.read(Data(text.utf8), fileName: "History.qif")
        let sheet = try #require(table.sheets.first)
        #expect(
            sheet.headers == ["Date", "Amount", "Payee", "Memo", "Category", "Transfer", "Account", "Account type"])
        #expect(
            sheet.rows == [
                ["2026-10-05", "-1234.50", "Market", "", "Food:Groceries", "", "Everyday", "bank"],
                ["2026-10-06", "-40.00", "", "", "", "Savings", "Everyday", "bank"],
                ["2026-10-25", "-20.00", "Hotel", "Split 1 of 2", "Lodging", "", "Travel card", "credit"],
                [
                    "2026-10-25", "-10.00", "Hotel", "To airport; Split 2 of 2", "Travel:Taxi", "", "Travel card",
                    "credit",
                ],
            ])
    }

    @Test("An XLSX workbook skips a title row and reads dates, numbers, formulas, and shared strings")
    func xlsx() throws {
        let data = try NativeWorkbookSamples.xlsx()
        let table = try NativeBankFileReader.read(data, fileName: "Workbook.xlsx")
        let sheet = try #require(table.sheets.first)
        #expect(table.format == .xlsx)
        #expect(sheet.name == "October")
        #expect(sheet.headers == ["Date", "Amount", "Category"])
        #expect(sheet.rows == [["2026-10-03", "-25", "Food:Cafe"], ["2026-10-04", "12.75", "Gifts"]])
        #expect(sheet.rowIDs == ["October row 3", "October row 4"])
        #expect(table.formulaCount == 1)
    }

    @Test(arguments: ["#,##0.00 USD", "#,##0.00 JPY", "#,##0.00 \"CAD\""])
    func currencyCellsAreNumeric(_ code: String) {
        #expect(!NativeWorkbookCell.isDateFormat(id: 164, code: code))
        #expect(NativeWorkbookCell.isDateFormat(id: 164, code: "yyyy-mm-dd"))
    }

    @Test("An XLS workbook reads labels, RK and float numbers, and date cells")
    func xls() throws {
        let data = NativeWorkbookSamples.xls()
        let table = try NativeBankFileReader.read(data, fileName: "Workbook.xls")
        let sheet = try #require(table.sheets.first)
        #expect(table.format == .xls)
        #expect(sheet.name == "Sheet1")
        #expect(sheet.headers == ["Date", "Amount", "Payee"])
        #expect(sheet.rows == [["2026-10-03", "-25", "Bakery"], ["2026-10-04", "12.75", "Refund"]])
    }

    @Test("A password-protected workbook is locked")
    func lockedWorkbook() {
        #expect(throws: NativeBankFileError.lockedWorkbook) {
            try NativeBankFileReader.read(NativeWorkbookSamples.encryptedPackage(), fileName: "Protected.xlsx")
        }
    }

    @Test("ORIGCURRENCY keeps the statement currency and a transfer account type is ignored")
    func ofxOriginalCurrency() throws {
        let text = """
            <OFX><STMTRS><CURDEF>USD<BANKACCTFROM><ACCTTYPE>CHECKING</BANKACCTFROM><BANKTRANLIST>
            <STMTTRN><DTPOSTED>20261001<TRNAMT>-45<FITID>X1<ORIGCURRENCY><CURRATE>1.1<CURSYM>EUR</ORIGCURRENCY>
            <BANKACCTTO><ACCTTYPE>SAVINGS</BANKACCTTO></STMTTRN>
            </BANKTRANLIST></STMTRS>
            <STMTRS><CURDEF>USD<BANKTRANLIST><STMTTRN><DTPOSTED>20261002<TRNAMT>5<FITID>X2</STMTTRN>
            </BANKTRANLIST></STMTRS></OFX>
            """
        let sheet = try #require(try NativeBankFileReader.read(Data(text.utf8), fileName: "s.ofx").sheets.first)
        #expect(sheet.column("Currency") == ["USD", "USD"])
        #expect(sheet.column("Account") == ["Checking 1", "Checking 2"])
    }

    @Test("Hostile workbook structures fail without a crash or a hang")
    func hostileWorkbooks() throws {
        let sheet = """
            <worksheet><sheetData><row r="-9223372036854775808"><c r="AAAAAAAAAAAAAAA1"><v>1</v></c></row>\
            <row r="1"><c r="A1" t="inlineStr"><is><t>Date</t></is></c><c r="ZZZZZZ1"><v>2</v></c></row>\
            </sheetData></worksheet>
            """
        let workbook = """
            <workbook xmlns:r="r"><sheets><sheet name="S" r:id="rId1"/></sheets></workbook>
            """
        let rels = #"<Relationships><Relationship Id="rId1" Target="worksheets/sheet1.xml"/></Relationships>"#
        let data = try NativeWorkbookSamples.zip([
            ("xl/workbook.xml", workbook), ("xl/_rels/workbook.xml.rels", rels), ("xl/worksheets/sheet1.xml", sheet),
        ])
        #expect(throws: NativeBankFileError.self) { try NativeBankFileReader.read(data, fileName: "w.xlsx") }
        var loop = [UInt8](
            NativeWorkbookSamples.compoundFile(name: "Workbook", stream: [UInt8](repeating: 0, count: 4_200)))
        loop[68] = 0; loop[69] = 0; loop[70] = 0; loop[71] = 0
        #expect(throws: NativeBankFileError.self) { try NativeBankFileReader.read(Data(loop), fileName: "w.xls") }
    }

    @Test("A table with no header line keeps its first row")
    func noHeader() throws {
        let text = "2026-09-01,Coffee,-4.50,EUR\n2026-09-02,Refund,25.00,EUR\n"
        let sheet = try #require(try NativeBankFileReader.read(Data(text.utf8), fileName: "Bank.csv").sheets.first)
        #expect(sheet.rows.map { $0[1] } == ["Coffee", "Refund"])
        #expect(sheet.headers == ["Column 1", "Column 2", "Column 3", "Column 4"])
    }

    @Test(
        "A bank table with an unknown date form is still a table",
        arguments: [
            "Buchungstag;Text;Betrag\n01.09.26;Kaffee;-4,50\n",
            "Type,Started Date,Amount\nCARD,2026-09-01 10:22:33,-4.50\n",
        ])
    func unknownDateForm(text: String) throws {
        let sheet = try #require(try NativeBankFileReader.read(Data(text.utf8), fileName: "Bank.csv").sheets.first)
        #expect(sheet.rows.count == 1)
    }
}
