import Foundation
import Testing
@testable import VeyrandiApplication
import VeyrandiCore

@Suite("Import cells that the chosen convention cannot read fail")
struct NativeImportValueRulesTests {
    @Test("A group mark is accepted only before groups of three digits")
    func groupMarks() throws {
        #expect(try NativeImportValues.amount("1,234.56", decimalSeparator: ".") == ExactDecimal("1234.56"))
        #expect(try NativeImportValues.amount("1.234,56", decimalSeparator: ",") == ExactDecimal("1234.56"))
        #expect(try NativeImportValues.amount("-1,234", decimalSeparator: ".") == ExactDecimal("-1234"))
        #expect(try NativeImportValues.amount("1 234,5", decimalSeparator: ",") == ExactDecimal("1234.5"))
        #expect(try NativeImportValues.amount("(1'234.50)", decimalSeparator: ".") == ExactDecimal("-1234.50"))
        for (text, separator) in [("12,50", "."), ("12.50", ","), ("1,23,456", "."), ("1.5,25", "."), ("1,2345", ".")] {
            #expect(throws: DomainValidationError.invalidValue("import amount"), "\(text)") {
                try NativeImportValues.amount(text, decimalSeparator: separator)
            }
        }
    }

    @Test("Spaces and apostrophes cannot alter the value of malformed amounts")
    func malformedSpaceAndApostropheGroups() throws {
        #expect(try NativeImportValues.amount("1\u{202F}234.50", decimalSeparator: ".") == ExactDecimal("1234.50"))
        for text in ["-12 50", "-12'50", "12.5 0", "12.5'0", "1 234,567", "1  234"] {
            #expect(throws: DomainValidationError.invalidValue("import amount"), "\(text)") {
                try NativeImportValues.amount(text, decimalSeparator: ".")
            }
        }
    }

    @Test("Two signs on one amount fail")
    func twoSigns() {
        #expect(throws: DomainValidationError.invalidValue("import amount")) {
            try NativeImportValues.amount("-5-", decimalSeparator: ".")
        }
        #expect(throws: DomainValidationError.invalidValue("import amount")) {
            try NativeImportValues.amount("+5-", decimalSeparator: ".")
        }
    }

    @Test("Padded cells still show their decimal comma")
    func paddedCells() {
        #expect(NativeImportValues.decimalSeparator(for: ["-12,50 ", "3,10 ", "7"]) == ",")
    }

    @Test("A literal or padding letter in a number format does not make a date")
    func literalLettersInANumberFormat() {
        #expect(!NativeWorkbookCell.isDateFormat(id: 164, code: #"0.00\ \d"#))
        #expect(!NativeWorkbookCell.isDateFormat(id: 164, code: "_-* #,##0.00 _D_M_-"))
        #expect(NativeWorkbookCell.isDateFormat(id: 164, code: #"dd\.mm\.yyyy"#))
        #expect(NativeWorkbookCell.isDateFormat(id: 164, code: "yyyy-mm-dd"))
    }

    @Test("A day-first QIF file keeps one order for every record")
    func dayFirstQIF() throws {
        let text = "!Type:Bank\nD13/01/2026\nT-5.00\nPFirst\n^\nD05/01/2026\nT-6.00\nPSecond\n^\n"
        let sheet = try #require(try NativeBankFileReader.read(Data(text.utf8), fileName: "uk.qif").sheets.first)
        #expect(sheet.rows.map { $0[0] } == ["2026-01-13", "2026-01-05"])
        let american = "!Type:Bank\nD01/13/2026\nT-5.00\nPFirst\n^\nD01/05/2026\nT-6.00\nPSecond\n^\n"
        let monthFirst = try #require(
            try NativeBankFileReader.read(Data(american.utf8), fileName: "us.qif").sheets.first)
        #expect(monthFirst.rows.map { $0[0] } == ["2026-01-13", "2026-01-05"])
    }

    @Test("An OFX file is read in the character set that its header states")
    func statedCharacterSet() throws {
        var data = Data("OFXHEADER:100\nDATA:OFXSGML\nENCODING:USASCII\nCHARSET:1252\n\n".utf8)
        data.append(Data("<OFX><STMTRS><CURDEF>EUR<STMTTRN><DTPOSTED>20261005<TRNAMT>-5.00<FITID>1<NAME>Caf".utf8))
        data.append(0xE9)
        data.append(Data("</STMTTRN></STMTRS></OFX>".utf8))
        let sheet = try #require(try NativeBankFileReader.read(data, fileName: "bank.ofx").sheets.first)
        #expect(sheet.rows.first?[3] == "Café")
    }

    @Test("An OFX file that states ISO-8859-15 reads the euro sign, and one that states no set offers the choice")
    func latin9AndChosenCharacterSet() throws {
        func file(_ header: String, name: [UInt8]) -> Data {
            var data = Data(header.utf8)
            data.append(Data("<OFX><STMTRS><CURDEF>EUR<STMTTRN><DTPOSTED>20261005<TRNAMT>-5.00<FITID>1<NAME>".utf8))
            data.append(contentsOf: name)
            data.append(Data("</STMTTRN></STMTRS></OFX>".utf8))
            return data
        }
        let euro = file("<?xml version=\"1.0\" encoding=\"ISO-8859-15\"?>\n", name: [0x35, 0x20, 0xA4])
        let stated = try NativeImportFile.open(euro, fileName: "bank.ofx")
        #expect(stated.table.sheets.first?.rows.first?[3] == "5 €" && stated.encodings.isEmpty)
        let baltic = try #require("Kavinė Žalia".data(using: NativeTextEncoding.windows1257.encoding))
        let latin7 = file("<?xml version=\"1.0\" encoding=\"ISO-8859-13\"?>\n", name: [UInt8](baltic))
        #expect(try NativeImportFile.open(latin7, fileName: "bank.ofx").encodings.contains(.windows1257))
        let plain = file("OFXHEADER:100\nDATA:OFXSGML\n\n", name: [UInt8](baltic))
        let detected = try NativeImportFile.open(plain, fileName: "bank.ofx")
        #expect(detected.table.encoding == .windows1252 && detected.encodings.contains(.windows1257))
        let chosen = try NativeImportFile.open(plain, fileName: "bank.ofx", encoding: .windows1257)
        #expect(chosen.table.sheets.first?.rows.first?[3] == "Kavinė Žalia")
    }

    @Test("Only a bank FITID on the same account identifies a row across statements")
    func overlappingOFX() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        func file(_ rows: String) throws -> NativeImportFile {
            let text = "<OFX><STMTRS><CURDEF>EUR<BANKTRANLIST>\(rows)</BANKTRANLIST></STMTRS></OFX>"
            return try NativeImportFile.open(Data(text.utf8), fileName: "Bank.ofx")
        }
        let first = "<STMTTRN><DTPOSTED>20261005<TRNAMT>-25.00<FITID>A1</STMTTRN>"
        let second = "<STMTTRN><DTPOSTED>20261006<TRNAMT>-10.00<FITID>A2</STMTTRN>"
        let original = try file(first)
        var settings = NativeImportSettings.suggested(for: original)
        settings.target = fixture.sourceUnit.id
        func preview(_ file: NativeImportFile) -> NativeImportPreview {
            NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        }
        func apply(_ file: NativeImportFile) throws {
            let command = try NativeImportCommand.prepare(
                preview(file), file: file, read: fixture.read(book), deviceID: fixture.device, instant: fixture.instant)
            book = try book.applying(command, at: fixture.instant).book
        }
        try apply(original)
        let overlap = try file(first + second + second)
        #expect(preview(overlap).rows.map(\.state) == [.duplicate, .ready, .duplicate])
        try apply(overlap)
        let ref = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let day = try FinancialDate(year: 2026, month: 10, day: 6)
        let expected = try Money("465", currency: .eur)
        #expect(try book.balance(for: ref, asOf: day).basis == .anchored(expected))
        settings.target = fixture.destinationUnit.id
        #expect(preview(original).rows.map(\.state) == [.ready])
        try apply(original)
        let unnamed = try file(first.replacingOccurrences(of: "<FITID>A1", with: ""))
        try apply(unnamed)
        let other = try file(second.replacingOccurrences(of: "<FITID>A2", with: ""))
        #expect(preview(other).rows.map(\.state) == [.ready])
    }

    @Test("A row with a payee and a note matches the record that an earlier file made from it")
    func overlappingStatements() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let first = try NativeImportFile.open(
            Data("Date,Amount,Payee,Note\n2026-09-24,-12.50,Bakery,fresh bread\n".utf8), fileName: "September.csv")
        var settings = NativeImportSettings.suggested(for: first)
        settings.target = fixture.sourceUnit.id
        let earlier = try NativeImportCommand.prepare(
            NativeImportEvaluation.evaluate(first, settings: settings, book: book), file: first,
            read: fixture.read(book), deviceID: fixture.device, instant: fixture.instant)
        book = try book.applying(earlier, at: fixture.instant).book

        let second = try NativeImportFile.open(
            Data("Date,Amount,Payee,Note\n2026-09-24,-12.50,Bakery,fresh bread\n2026-09-25,-3,Kiosk,water\n".utf8),
            fileName: "Overlap.csv")
        var next = NativeImportSettings.suggested(for: second)
        next.target = fixture.sourceUnit.id
        let preview = NativeImportEvaluation.evaluate(second, settings: next, book: book)
        guard case .possibleDuplicate = try #require(preview.rows.first).state else {
            Issue.record("Expected a possible duplicate, got \(String(describing: preview.rows.first?.state))")
            return
        }
        #expect(preview.rows.last?.state == .ready)
    }
}
