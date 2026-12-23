import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native bank import reading rules")
struct NativeImportReadingRulesTests {
    private func workbook(_ sheetData: String) throws -> Data {
        let workbook = """
            <workbook xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">\
            <sheets><sheet name="Sheet" sheetId="1" r:id="rId1"/></sheets></workbook>
            """
        return try NativeWorkbookSamples.zip([
            ("xl/workbook.xml", workbook),
            (
                "xl/_rels/workbook.xml.rels",
                #"<Relationships><Relationship Id="rId1" Target="worksheets/s.xml"/></Relationships>"#
            ),
            ("xl/worksheets/s.xml", "<worksheet><sheetData>\(sheetData)</sheetData></worksheet>"),
        ])
    }

    private func text(_ value: String) -> String { #"<c t="inlineStr"><is><t>\#(value)</t></is></c>"# }

    @Test("Western bytes that are not UTF-8 read as Windows-1252, and Cyrillic bytes as Windows-1251")
    func legacyCharacterSets() throws {
        let western = try #require("Date,Amount,Payee\n2026-10-01,-12.50,Müller Café\n".data(using: .windowsCP1252))
        let table = try NativeBankFileReader.read(western, fileName: "Bank.csv")
        #expect(table.sheets[0].rows[0][2] == "Müller Café")
        let cyrillic = try #require("Дата;Сумма;Получатель\n01.10.2026;-12,50;Кофейня\n".data(using: .windowsCP1251))
        let russian = try NativeBankFileReader.read(cyrillic, fileName: "Bank.csv")
        #expect(russian.sheets[0].headers == ["Дата", "Сумма", "Получатель"])
        #expect(russian.sheets[0].rows[0][2] == "Кофейня")
    }

    @Test("The bytes give the character sets that the person can choose, the most likely first")
    func characterSetChoices() throws {
        let western = try #require("Zürich, café, señor, naïve\n".data(using: .windowsCP1252))
        #expect(
            NativeTextEncoding.choices(for: western)
                == [.windows1252, .windows1250, .windows1257, .windows1251, .windows1253])
        let cyrillic = try #require("Кофе и чай, 5 руб\n".data(using: .windowsCP1251))
        #expect(
            NativeTextEncoding.choices(for: cyrillic)
                == [.windows1251, .windows1253, .windows1252, .windows1250, .windows1257])
        #expect(NativeTextEncoding.choices(for: Data("Date,Кофе\n".utf8)) == [.utf8])
        #expect(NativeTextEncoding.choices(for: Data("Date,Amount\n".utf8)) == [.utf8], "ASCII is UTF-8")
        let wide = try #require("Date,Кофе\n".data(using: .utf16))
        #expect(NativeTextEncoding.choices(for: wide) == [.utf16])
        #expect(NativeTextEncoding.choices(for: Data([0x41, 0x00, 0x42])).isEmpty, "A zero byte is not text")
    }

    @Test("The person's choice reads the same bytes in the other character set")
    func chosenCharacterSet() throws {
        let data = try #require("Date,Amount,Payee\n2026-10-01,-12.50,Müller\n".data(using: .windowsCP1252))
        let detected = try NativeImportFile.open(data, fileName: "Bank.csv")
        #expect(detected.table.encoding == .windows1252)
        #expect(detected.encodings == [.windows1252, .windows1250, .windows1257, .windows1251, .windows1253])
        #expect(NativeImportSettings.suggested(for: detected).encoding == .windows1252)
        let chosen = try NativeImportFile.open(data, fileName: "Bank.csv", encoding: .windows1251)
        #expect(chosen.table.sheets[0].rows[0][2] == "Mьller")
        #expect(chosen.digest == detected.digest, "The rows keep their identities")
        #expect(throws: NativeBankFileError.unreadable) {
            try NativeImportFile.open(data, fileName: "Bank.csv", encoding: .utf8)
        }
        let plain = try NativeImportFile.open(Data("Date,Amount\n2026-10-01,5\n".utf8), fileName: "Bank.csv")
        #expect(plain.encodings == [.utf8], "One character set leaves no choice")
        #expect(try NativeImportFile.open(NativeWorkbookSamples.xlsx(), fileName: "Book.xlsx").encodings.isEmpty)
    }

    @Test("UTF-16 without a byte order mark is read from the zero bytes of its ASCII characters")
    func wideWithoutAMark() throws {
        let text = "Дата;Сумма;Получатель\n01.10.2026;-12,50;Кофейня\n"
        for order in [String.Encoding.utf16LittleEndian, .utf16BigEndian] {
            let data = try #require(text.data(using: order))
            #expect(data.first != 0xFF && data.first != 0xFE)
            #expect(NativeTextEncoding.choices(for: data) == [.utf16])
            let table = try NativeBankFileReader.read(data, fileName: "Bank.csv")
            #expect(table.encoding == .utf16)
            #expect(table.sheets[0].rows[0] == ["01.10.2026", "-12,50", "Кофейня"])
        }
        #expect(NativeTextEncoding.choices(for: Data([0x50, 0x4B, 0x03, 0x04, 0x00, 0x00, 0x41, 0x00])).isEmpty)
        #expect(NativeTextEncoding.choices(for: Data("Date,Amount,Payee,Note\n".utf8) + Data([0x00, 0x41])).isEmpty)
        #expect(NativeTextEncoding.choices(for: Data([0x41, 0x00, 0x02, 0x00, 0x42, 0x00, 0x1F, 0x00])).isEmpty)
    }

    @Test("The bytes give Central European and Greek text first where they can tell the page")
    func otherCodePages() throws {
        let polish = try #require(
            "Data;Kwota;Odbiorca\n01.10.2026;-12,50;Piekarnia, zapłata kartą\n".data(using: .windowsCP1250))
        #expect(
            NativeTextEncoding.choices(for: polish)
                == [.windows1250, .windows1252, .windows1257, .windows1251, .windows1253])
        #expect(
            try NativeBankFileReader.read(polish, fileName: "Bank.csv").sheets[0].rows[0][2].hasSuffix("zapłata kartą"))
        let city = try #require("Date,Payee\n2026-10-01,Źródło\n".data(using: .windowsCP1250))
        #expect(NativeTextEncoding.choices(for: city).first == .windows1250)
        #expect(!NativeTextEncoding.choices(for: city).contains(.windows1252))
        let greek = try #require("Ημερομηνία;Ποσό;Περιγραφή\n01.10.2026;-12,50;Καφές\n".data(using: .windowsCP1253))
        #expect(NativeTextEncoding.choices(for: greek).prefix(2) == [.windows1253, .windows1251])
        #expect(try NativeBankFileReader.read(greek, fileName: "Bank.csv").sheets[0].rows[0][2] == "Καφές")
        let signs = try #require("Item;Price\nGas 12 m³;£5\n¿Qué?;café 1¼\n".data(using: .windowsCP1252))
        #expect(NativeTextEncoding.choices(for: signs).first == .windows1252)
    }

    @Test("A page that the bytes cannot tell apart is the person's choice on the map step")
    func chosenCodePage() throws {
        let text = "Data;Suma;Gavėjas\n2026-10-01;-12,50;Kavinė Žalia\n"
        let data = try #require(text.data(using: NativeTextEncoding.windows1257.encoding))
        let detected = try NativeImportFile.open(data, fileName: "Bank.csv")
        #expect(detected.table.encoding == .windows1252)
        #expect(detected.encodings.contains(.windows1257))
        let chosen = try NativeImportFile.open(data, fileName: "Bank.csv", encoding: .windows1257)
        #expect(chosen.table.sheets[0].headers == ["Data", "Suma", "Gavėjas"])
        #expect(chosen.table.sheets[0].rows[0][2] == "Kavinė Žalia")
        let czech = try #require("Datum;Popis\n2026-10-01;Pekařství\n".data(using: .windowsCP1250))
        let other = try NativeImportFile.open(czech, fileName: "Bank.csv", encoding: .windows1250)
        #expect(other.table.sheets[0].rows[0][1] == "Pekařství")
        #expect(other.digest == (try NativeImportFile.open(czech, fileName: "Bank.csv")).digest)
    }

    @Test("Dates that fit day first and month first carry the mark")
    func ambiguousDates() throws {
        func settings(_ dates: [String]) throws -> NativeImportSettings {
            let rows = dates.map { "\($0),-5" }.joined(separator: "\n")
            let file = try NativeImportFile.open(Data("Date,Amount\n\(rows)\n".utf8), fileName: "Bank.csv")
            return NativeImportSettings.suggested(for: file)
        }
        var ambiguous = try settings(["03/04/2026", "12/11/2026"])
        #expect(ambiguous.dateFormat == "dd.MM.yyyy")
        #expect(ambiguous.otherDateOrder == "MM/dd/yyyy")
        ambiguous.dateFormat = "MM/dd/yyyy"
        #expect(ambiguous.otherDateOrder == "dd/MM/yyyy", "The other order with the same separator")
        ambiguous.dateFormat = "yyyy-MM-dd"
        #expect(ambiguous.otherDateOrder == nil, "A pattern that reads no cell has no other order")
        let dayFirst = try settings(["03/04/2026", "25/11/2026"])
        #expect(dayFirst.ambiguousDateFormats.isEmpty && dayFirst.otherDateOrder == nil)
        #expect(try settings(["03/25/2026"]).dateFormat == "MM/dd/yyyy")
        #expect(try settings(["2026-04-03"]).otherDateOrder == nil)
    }

    @Test("One new category name under two groups is one category, and the plan names the other group")
    func categoryUnderTwoGroups() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let text = """
            Date,Amount,Category
            2026-09-24,-10,Car:Insurance
            2026-09-24,-20,Home:Insurance
            2026-09-24,-30,car:insurance
            2026-09-24,-40,Home:Rent
            """
        let file = try NativeImportFile.open(Data(text.utf8), fileName: "Bank.csv")
        var settings = NativeImportSettings.suggested(for: file)
        settings.target = fixture.sourceUnit.id
        let preview = NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        #expect(preview.createdCategories.map(\.name) == ["Insurance", "Rent"])
        #expect(preview.createdCategories.map(\.group) == ["Car", "Home"])
        #expect(preview.createdCategories.map(\.otherGroups) == [["Home"], []])
        settings.excluded = ["row 2"]
        let without = NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        #expect(without.createdCategories.first?.otherGroups == [])
    }

    @Test("The read of a sheet stops at the row limit, and cells past the column limit are not kept")
    func sheetLimits() throws {
        let row = "<row><c><v>1</v></c><c><v>2</v></c></row>"
        let many = Data(("<worksheet><sheetData>" + String(repeating: row, count: 100_001)).utf8)
        #expect(try NativeXLSXParts.cells(many, strings: [], dateStyles: []) == nil)
        let wide = "<row>" + String(repeating: "<c><v>1</v></c>", count: 300) + "</row>"
        let cells = try #require(
            try NativeXLSXParts.cells(
                Data("<worksheet><sheetData>\(wide)</sheetData></worksheet>".utf8), strings: [], dateStyles: []))
        #expect(cells.grid[0]?.count == NativeWorkbookGrid.maximumColumns)
        #expect(throws: NativeBankFileError.unreadable) {
            try NativeXLSXParts.cells(Data("<worksheet><sheetData><row>".utf8), strings: [], dateStyles: [])
        }
    }

    @Test("A sheet part inflates as a stream, so the read leaves a sheet over the row limit before its end")
    func streamedSheet() throws {
        let workbook = """
            <workbook xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">\
            <sheets><sheet name="Large" sheetId="1" r:id="rId1"/><sheet name="Small" sheetId="2" r:id="rId2"/>\
            </sheets></workbook>
            """
        let relationships = """
            <Relationships><Relationship Id="rId1" Target="worksheets/large.xml"/>\
            <Relationship Id="rId2" Target="worksheets/small.xml"/></Relationships>
            """
        let row = "<row><c><v>1</v></c><c><v>2</v></c></row>"
        let large = "<worksheet><sheetData>" + String(repeating: row, count: 150_000) + "</sheetData></worksheet>"
        let small = "<worksheet><sheetData>\(row)\(row)</sheetData></worksheet>"
        let entries = [
            ("xl/workbook.xml", workbook), ("xl/_rels/workbook.xml.rels", relationships),
            ("xl/worksheets/large.xml", large), ("xl/worksheets/small.xml", small),
        ]
        let cut = try NativeWorkbookSamples.zip(entries, packedPrefix: ["xl/worksheets/large.xml": 0.9])
        #expect(try NativeXLSXReader.read(cut).sheets.map(\.name) == ["Small"])
        let broken = try NativeWorkbookSamples.zip(entries, packedPrefix: ["xl/worksheets/small.xml": 0.5])
        #expect(throws: NativeBankFileError.unreadable) { try NativeXLSXReader.read(broken) }
    }

    @Test("A cancelled evaluation stops and gives no rows")
    func cancelledEvaluation() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let file = try NativeImportFile.open(
            Data("Date,Amount\n2026-09-24,-1\n2026-09-24,-2\n".utf8), fileName: "Bank.csv")
        var checks = 0
        #expect(throws: CancellationError.self) {
            try NativeImportEvaluation.evaluate(file, settings: .suggested(for: file), book: book) {
                checks += 1
                if checks == 2 { throw CancellationError() }
            }
        }
        #expect(checks == 2)
    }

    @Test("A QIF file in a Western code page keeps its accented letters")
    func legacyQIF() throws {
        let data = try #require("!Type:Bank\nD10/01/2026\nT-12.50\nPMüller Café\n^\n".data(using: .windowsCP1252))
        let table = try NativeBankFileReader.read(data, fileName: "History.qif")
        #expect(table.sheets[0].rows[0][2] == "Müller Café")
    }

    @Test("Cells without a reference take the next column of their row")
    func cellsWithoutAReference() throws {
        let data = try workbook(
            "<row>\(text("Date"))\(text("Amount"))\(text("Payee"))</row>"
                + "<row>\(text("2026-10-03"))<c><v>-25</v></c>\(text("Bakery"))</row>")
        let sheet = try #require(try NativeXLSXReader.read(data).sheets.first)
        #expect(sheet.headers == ["Date", "Amount", "Payee"])
        #expect(sheet.rows == [["2026-10-03", "-25", "Bakery"]])
    }

    @Test("A cell without a reference follows a cell that has one")
    func mixedReferences() throws {
        let data = try workbook(
            #"<row r="1"><c r="B1" t="inlineStr"><is><t>Date</t></is></c>"# + "\(text("Amount"))</row>"
                + #"<row r="2"><c r="B2" t="inlineStr"><is><t>2026-10-03</t></is></c><c><v>7</v></c></row>"#)
        let sheet = try #require(try NativeXLSXReader.read(data).sheets.first)
        #expect(sheet.rows == [["", "2026-10-03", "7"]])
    }

    @Test("An ISO 8601 date cell reads as its day")
    func isoDateCells() throws {
        let data = try workbook(
            #"<row r="1"><c r="A1" t="inlineStr"><is><t>Date</t></is></c>"#
                + #"<c r="B1" t="inlineStr"><is><t>Amount</t></is></c></row>"#
                + #"<row r="2"><c r="A2" t="d"><v>2026-10-03T00:00:00Z</v></c><c r="B2"><v>-25</v></c></row>"#
                + #"<row r="3"><c r="A3" t="d"><v>2026-10-04</v></c><c r="B3"><v>3</v></c></row>"#)
        let sheet = try #require(try NativeXLSXReader.read(data).sheets.first)
        #expect(sheet.rows == [["2026-10-03", "-25"], ["2026-10-04", "3"]])
    }

    @Test("The spreadsheet CSV starts with a byte order mark, and the import reads it back")
    func ownSpreadsheet() throws {
        let fixture = try NativeRecordFixture()
        let food = try VeyrandiCore.Category(
            metadata: fixture.metadata, name: "Еда", applicability: .expense, color: .housing)
        let initial = try fixture.book([fixture.event(.income, "10")])
        let event = try fixture.event(.expense, "12.5", category: food)
        let command = try fixture.base.command("expense", [.category(food), .event(event)], detailed: true)
        let book = try initial.applying(command, at: fixture.later).book
        let bytes = try NativeRecordCSV.encode([event.id], book: book).data
        #expect(bytes.starts(with: [0xEF, 0xBB, 0xBF]))
        let table = try NativeBankFileReader.read(bytes, fileName: "Veyrandi.csv")
        #expect(
            table.sheets[0].headers == [
                "Date", "Kind", "Amount", "Currency", "Account", "Category", "Note", "Payee", "EventID",
                "ComponentID", "MovementID", "AllocationID", "AllocationAmount", "AllocationCurrency", "AllocationNote",
                "ComponentAmount", "ComponentCurrency",
            ])
        #expect(table.sheets[0].rows[0][5] == "[text] Еда")
    }

    @Test("Records that the person moved to Trash one by one stay imported")
    func everyRecordTrashedSingly() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let file = try NativeImportFile.open(
            Data("Date,Amount,Payee\n2026-09-24,-12.50,Bakery\n2026-09-24,300,Employer\n".utf8), fileName: "Bank.csv")
        var settings = NativeImportSettings.suggested(for: file)
        settings.target = fixture.sourceUnit.id
        let command = try NativeImportCommand.prepare(
            NativeImportEvaluation.evaluate(file, settings: settings, book: book), file: file,
            read: fixture.read(book), deviceID: fixture.device, instant: fixture.instant)
        book = try book.applying(command, at: fixture.instant).book
        for event in book.events {
            let trash = try NativeRecordActions.trash(
                [.init(spaceID: book.spaceID, id: event.id)], book: book, deviceID: fixture.device,
                operationID: UUID(), at: fixture.instant)
            book = try book.applying(trash, at: fixture.instant).book
        }
        #expect(book.trash.count == 2)
        let again = NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        #expect(again.rows.map(\.state) == [.duplicate, .duplicate])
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
