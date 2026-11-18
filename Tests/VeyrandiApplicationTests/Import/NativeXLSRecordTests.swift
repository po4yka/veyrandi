import Foundation
import Testing
@testable import VeyrandiApplication

/// A BIFF8 workbook written record by record. Each sheet gets its BOUNDSHEET position from the layout, so a test
/// states only the records that it checks.
private struct BIFFWorkbook {
    struct Sheet {
        var name: String
        var visibility: UInt8 = 0
        var kind: UInt8 = 0
        var position: Int?
        var cells: [[UInt8]]
    }

    typealias Bytes = NativeWorkbookSamples
    var version = 0x0600
    /// Records between the globals BOF and the sheet list.
    var globals: [[UInt8]] = []
    /// Raw BOUNDSHEET records after the built ones.
    var extraSheets: [[UInt8]] = []
    /// Records after the sheet list, such as the shared string table.
    var trailer: [[UInt8]] = []
    var sheets: [Sheet] = []

    func stream() -> [UInt8] {
        let bof = { (kind: Int) in
            Bytes.record(0x0809, Bytes.le16(version) + Bytes.le16(kind) + [UInt8](repeating: 0, count: 12))
        }
        let head = bof(0x0005) + globals.flatMap { $0 }
        let tail = extraSheets.flatMap { $0 } + trailer.flatMap { $0 } + Bytes.record(0x000A, [])
        var position = head.count + sheets.reduce(0) { $0 + 12 + $1.name.utf8.count } + tail.count
        var list: [UInt8] = []
        var bodies: [UInt8] = []
        for sheet in sheets {
            let body = bof(0x0010) + sheet.cells.flatMap { $0 } + Bytes.record(0x000A, [])
            let name = Array(sheet.name.utf8)
            list += Bytes.record(
                0x0085,
                Bytes.le32(sheet.position ?? position) + [sheet.visibility, sheet.kind, UInt8(name.count), 0] + name)
            position += body.count
            bodies += body
        }
        let stream = head + list + tail + bodies
        return stream + Bytes.record(0x1234, [UInt8](repeating: 0, count: max(0, 4_200 - stream.count)))
    }

    func data() -> Data { Bytes.compoundFile(name: "Workbook", stream: stream()) }
}

/// Cell and globals records. A compressed string has one byte for each character; a wide string has UTF-16 units.
private enum BIFF {
    typealias Bytes = NativeWorkbookSamples

    static func text(_ value: String, wide: Bool = false) -> [UInt8] {
        if wide { return [0x01] + value.utf16.flatMap { Bytes.le16(Int($0)) } }
        return [0x00] + value.unicodeScalars.map { UInt8($0.value) }
    }
    static func cell(_ row: Int, _ column: Int, _ style: Int) -> [UInt8] {
        Bytes.le16(row) + Bytes.le16(column) + Bytes.le16(style)
    }
    static func label(_ row: Int, _ column: Int, _ value: String, wide: Bool = false, type: Int = 0x0204) -> [UInt8] {
        Bytes.record(type, cell(row, column, 0) + Bytes.le16(value.utf16.count) + text(value, wide: wide))
    }
    static func sharedLabel(_ row: Int, _ column: Int, _ index: Int) -> [UInt8] {
        Bytes.record(0x00FD, cell(row, column, 0) + Bytes.le32(index))
    }
    static func number(_ row: Int, _ column: Int, _ value: Double, style: Int = 0) -> [UInt8] {
        Bytes.record(0x0203, cell(row, column, style) + Bytes.le64(value))
    }
    static func rk(_ row: Int, _ column: Int, _ value: Int, style: Int = 0) -> [UInt8] {
        Bytes.record(0x027E, cell(row, column, style) + Bytes.le32(value))
    }
    /// An RK integer: the value shifted left by two with the integer flag, and the divide-by-100 flag on request.
    static func rkInteger(_ value: Int, hundredths: Bool = false) -> Int {
        Int(UInt32(bitPattern: Int32(value << 2 | 0x02 | (hundredths ? 0x01 : 0))))
    }
    static func format(_ index: Int, _ code: String) -> [UInt8] {
        Bytes.record(0x041E, Bytes.le16(index) + Bytes.le16(code.utf16.count) + text(code))
    }
    static func style(format: Int) -> [UInt8] {
        Bytes.record(0x00E0, Bytes.le16(0) + Bytes.le16(format) + [UInt8](repeating: 0, count: 16))
    }
    /// A FORMULA record: the cell, the eight result bytes, the flags, the chain field, and an empty expression.
    static func formula(_ row: Int, _ column: Int, result: [UInt8]) -> [UInt8] {
        Bytes.record(0x0006, cell(row, column, 0) + result + Bytes.le16(0) + Bytes.le32(0) + Bytes.le16(0))
    }
    /// A non-number result: the kind byte (0 text, 1 logical, 2 error), one value byte, then 0xFFFF at the end.
    static func special(kind: UInt8, value: UInt8 = 0) -> [UInt8] { [kind, 0, value, 0, 0, 0, 0xFF, 0xFF] }
    static func formulaText(_ value: String) -> [UInt8] {
        Bytes.record(0x0207, Bytes.le16(value.utf16.count) + text(value))
    }
}

@Suite("Native XLS record reading")
struct NativeXLSRecordTests {
    typealias Bytes = NativeWorkbookSamples

    private static func table(_ workbook: BIFFWorkbook) throws -> NativeBankFileTable {
        try NativeXLSReader.read(workbook.data())
    }

    private static func smallSheet(_ name: String, position: Int? = nil) -> BIFFWorkbook.Sheet {
        .init(
            name: name, position: position,
            cells: [BIFF.label(0, 0, "Date"), BIFF.label(0, 1, "Amount"), BIFF.label(1, 0, "x"), BIFF.number(1, 1, 5)])
    }

    @Test("Sheet list entries that name one position give that sheet once")
    func repeatedSheetPositionIsReadOnce() throws {
        // The globals take 20 bytes, each list entry 12 bytes and its name, and the end record 4 bytes.
        let first = 20 + 3 * 13 + 4
        let workbook = BIFFWorkbook(sheets: [
            Self.smallSheet("A"), Self.smallSheet("B", position: first), Self.smallSheet("C", position: first),
        ])
        #expect(try Self.table(workbook).sheets.map(\.name) == ["A"])
    }

    @Test("A workbook with more sheets than the limit is unreadable")
    func tooManySheetsAreUnreadable() throws {
        let most = BIFFWorkbook(sheets: (0..<NativeWorkbookGrid.maximumSheets).map { Self.smallSheet("S\($0)") })
        #expect(try Self.table(most).sheets.count == NativeWorkbookGrid.maximumSheets)
        let over = BIFFWorkbook(sheets: (0...NativeWorkbookGrid.maximumSheets).map { Self.smallSheet("S\($0)") })
        #expect(throws: NativeBankFileError.unreadable) { try Self.table(over) }
    }

    @Test("A sheet whose rows and widest row give more cells than the limit gives no sheet")
    func sparseWideSheetGivesNoSheet() throws {
        // Two cells make the sheet 256 columns wide, so 20,000 rows of one number are 5,120,256 padded cells.
        var wide: [Int: [Int: NativeWorkbookCell]] = [0: [0: .text("Date"), 255: .text("Amount")]]
        for row in 1...20_000 { wide[row] = [0: .number(1)] }
        let small: [Int: [Int: NativeWorkbookCell]] = [
            0: [0: .text("Date"), 1: .text("Amount")], 1: [0: .text("x"), 1: .number(5)],
        ]
        var budget = NativeWorkbookGrid.maximumCells
        #expect(NativeWorkbookGrid.sheet(name: "Wide", cells: wide, base1904: false, budget: &budget) == nil)
        #expect(budget == NativeWorkbookGrid.maximumCells)
        // A later sheet inside the limit is still read, and it takes its cells from the limit of the workbook.
        #expect(NativeWorkbookGrid.sheet(name: "Small", cells: small, base1904: false, budget: &budget) != nil)
        #expect(budget == NativeWorkbookGrid.maximumCells - 4)
        var spent = 3
        #expect(NativeWorkbookGrid.sheet(name: "Small", cells: small, base1904: false, budget: &spent) == nil)
    }

    @Test("A stream with more records than the limit is unreadable")
    func tooManyRecordsAreUnreadable() throws {
        let stream = (0..<11).flatMap { _ in Bytes.record(0x1234, []) }
        #expect(try NativeBIFFRecords.split(stream, limit: 11).count == 11)
        #expect(throws: NativeBankFileError.unreadable) { try NativeBIFFRecords.split(stream, limit: 10) }
    }

    @Test("A custom date format, the 1904 date base, RK and MULRK values, and wide labels")
    func numbersAndDates() throws {
        // 44836 days after 1904-01-01 is 2026-10-03: the 1900 serial 46298 minus the 1462 days between the bases.
        // One MULRK record: row 2 from column 0, three style and RK pairs, then the last column.
        let mulrk =
            Bytes.le16(2) + Bytes.le16(0) + Bytes.le16(1) + Bytes.le32(BIFF.rkInteger(44_837))
            + Bytes.le16(2) + Bytes.le32(0x4029_8000) + Bytes.le16(9) + Bytes.le32(BIFF.rkInteger(44_838))
            + Bytes.le16(2)
        let workbook = BIFFWorkbook(
            globals: [
                Bytes.record(0x0022, Bytes.le16(1)), BIFF.format(164, "dd/mm/yyyy"),
                BIFF.format(165, "\"EUR\" #,##0.00"), BIFF.style(format: 0), BIFF.style(format: 164),
                BIFF.style(format: 165),
            ],
            sheets: [
                .init(
                    name: "Konto",
                    cells: [
                        BIFF.label(0, 0, "Date"), BIFF.label(0, 1, "Amount"), BIFF.label(0, 2, "Fee"),
                        BIFF.label(0, 3, "Примечание", wide: true),
                        BIFF.number(1, 0, 44_836, style: 1),
                        BIFF.rk(1, 1, BIFF.rkInteger(-2_550, hundredths: true), style: 2),
                        BIFF.rk(1, 2, 0x4029_8001), BIFF.label(1, 3, "Café"),
                        Bytes.record(0x00BD, mulrk),
                    ])
            ])
        let table = try Self.table(workbook)
        let sheet = try #require(table.sheets.first)
        #expect(table.format == .xls)
        #expect(table.sheets.count == 1)
        #expect(sheet.name == "Konto")
        #expect(sheet.headers == ["Date", "Amount", "Fee", "Примечание"])
        // A float RK keeps the high bits of 12.75; its divide flag gives 0.1275. Style 9 has no XF, so no date.
        #expect(sheet.rows == [["2026-10-03", "-25.5", "0.1275", "Café"], ["2026-10-04", "12.75", "44838", ""]])
        #expect(table.formulaCount == 0)
    }

    @Test("Shared strings continue across CONTINUE records past rich text runs and a phonetic block")
    func continuedSharedStrings() throws {
        let strings =
            Bytes.le32(4) + Bytes.le32(4) + Bytes.le16(4) + BIFF.text("Date")
        // "Amount" has one rich text run of four bytes; the run crosses into the next record.
        let first = Bytes.le16(6) + [0x08] + Bytes.le16(1) + Array("Amount".utf8) + [0x01, 0x00]
        // "Payee" breaks after "Pa"; the rest starts again with an option byte and is wide.
        let second: [UInt8] = [0x02, 0x00] + Bytes.le16(5) + BIFF.text("Pa")
        let third: [UInt8] =
            [0x01] + "yee".utf16.flatMap { Bytes.le16(Int($0)) }
            + Bytes.le16(4) + [0x04] + Bytes.le32(3) + [0x43, 0x61, 0x66, 0xE9] + [0, 0, 0]
        let workbook = BIFFWorkbook(
            trailer: [
                Bytes.record(0x00FC, strings), Bytes.record(0x003C, first), Bytes.record(0x003C, second),
                Bytes.record(0x003C, third),
            ],
            sheets: [
                .init(
                    name: "Shared",
                    cells: [
                        BIFF.sharedLabel(0, 0, 0), BIFF.sharedLabel(0, 1, 1), BIFF.sharedLabel(0, 2, 2),
                        BIFF.number(1, 0, 1), BIFF.number(1, 1, 2), BIFF.sharedLabel(1, 2, 3),
                        BIFF.sharedLabel(1, 3, 99),
                    ])
            ])
        let sheet = try #require(try Self.table(workbook).sheets.first)
        #expect(sheet.headers == ["Date", "Amount", "Payee"])
        #expect(sheet.rows == [["1", "2", "Café"]])
    }

    @Test("A shared string table cut inside a string keeps the strings before the cut")
    func truncatedSharedStrings() throws {
        let strings =
            Bytes.le32(3) + Bytes.le32(3) + Bytes.le16(4) + BIFF.text("Date") + Bytes.le16(6) + BIFF.text("Amount")
            + Bytes.le16(9) + BIFF.text("Pa")
        let workbook = BIFFWorkbook(
            trailer: [Bytes.record(0x00FC, strings)],
            sheets: [
                .init(
                    name: "Cut",
                    cells: [
                        BIFF.sharedLabel(0, 0, 0), BIFF.sharedLabel(0, 1, 1), BIFF.sharedLabel(0, 2, 2),
                        BIFF.number(1, 0, 1), BIFF.number(1, 1, 2), BIFF.sharedLabel(1, 2, 2),
                    ])
            ])
        let sheet = try #require(try Self.table(workbook).sheets.first)
        #expect(sheet.headers == ["Date", "Amount"])
        #expect(sheet.rows == [["1", "2"]])
    }

    @Test("Formula cells give their cached number, text, and logical results; an error result stays empty")
    func formulaResults() throws {
        let workbook = BIFFWorkbook(sheets: [
            .init(
                name: "Formulas",
                cells: [
                    BIFF.label(0, 0, "Amount"), BIFF.label(0, 1, "Payee"),
                    // A rich label record carries its string at the same place as a plain label.
                    BIFF.label(0, 2, "Paid", type: 0x00D6),
                    // The text result is the first cell of its row.
                    BIFF.formula(1, 1, result: BIFF.special(kind: 0)), BIFF.formulaText("Bakery"),
                    BIFF.formula(1, 0, result: Bytes.le64(12.75)),
                    BIFF.formula(1, 2, result: BIFF.special(kind: 1, value: 1)),
                    BIFF.number(2, 0, -3),
                    BIFF.formula(2, 1, result: BIFF.special(kind: 2, value: 0x07)),
                    // A STRING record without a text formula before it belongs to no cell.
                    BIFF.formulaText("Orphan"),
                    BIFF.formula(2, 2, result: BIFF.special(kind: 1, value: 0)),
                ])
        ])
        let table = try Self.table(workbook)
        let sheet = try #require(table.sheets.first)
        #expect(sheet.headers == ["Amount", "Payee", "Paid"])
        #expect(sheet.rows == [["12.75", "Bakery", "TRUE"], ["-3", "", "FALSE"]])
        #expect(table.formulaCount == 5, "Each FORMULA record counts, whatever its result kind")
    }

    @Test("A label that ends inside its rich text or phonetic count is left out")
    func cutLabels() throws {
        let workbook = BIFFWorkbook(sheets: [
            .init(
                name: "Cut",
                cells: [
                    BIFF.label(0, 0, "Date"), BIFF.label(0, 1, "Amount"), BIFF.label(0, 2, "Payee"),
                    BIFF.label(0, 3, "Memo"), BIFF.number(1, 0, 1), BIFF.number(1, 1, 2),
                    // The run count is missing after the 0x08 option byte.
                    Bytes.record(0x0204, BIFF.cell(1, 2, 0) + Bytes.le16(5) + [0x08]),
                    // The phonetic size has two of its four bytes after the 0x04 option byte.
                    Bytes.record(0x0204, BIFF.cell(1, 3, 0) + Bytes.le16(5) + [0x04, 0x01, 0x00]),
                ])
        ])
        let sheet = try #require(try Self.table(workbook).sheets.first)
        #expect(sheet.headers == ["Date", "Amount", "Payee", "Memo"])
        #expect(sheet.rows == [["1", "2", "", ""]])
    }

    @Test("Hidden, chart, unplaced, and malformed sheet entries are left out")
    func sheetSelection() throws {
        let cells = [BIFF.label(0, 0, "Date"), BIFF.label(0, 1, "Amount"), BIFF.number(1, 0, 1), BIFF.number(1, 1, 2)]
        let workbook = BIFFWorkbook(
            extraSheets: [
                Bytes.record(0x0085, [1, 2, 3]),
                Bytes.record(0x0085, Bytes.le32(0) + [0, 0, 20, 0] + Array("Ab".utf8)),
            ],
            sheets: [
                .init(name: "Data", cells: cells),
                .init(name: "Secret", visibility: 1, cells: cells),
                .init(name: "Chart", kind: 2, cells: cells),
                .init(name: "Lost", position: 9_999_999, cells: cells),
            ])
        let table = try Self.table(workbook)
        #expect(table.sheets.map(\.name) == ["Data"])
        #expect(table.sheets.first?.rows == [["1", "2"]])
    }

    @Test("A record cut by the end of the stream ends the record list")
    func cutRecord() throws {
        let workbook = BIFFWorkbook(sheets: [
            .init(name: "Data", cells: [BIFF.label(0, 0, "Date"), BIFF.label(0, 1, "Amount"), BIFF.number(1, 1, 5)])
        ])
        let cut = workbook.stream() + Bytes.le16(0x0203) + Bytes.le16(0xFFFF) + [1, 2, 3]
        let table = try NativeXLSReader.read(Bytes.compoundFile(name: "Workbook", stream: cut))
        #expect(table.sheets.first?.rows == [["", "5"]])
    }

    @Test("Locked, BIFF5, and tableless workbooks fail with their own reason")
    func failures() {
        var locked = BIFFWorkbook(sheets: [.init(name: "Data", cells: [])])
        locked.globals = [Bytes.record(0x002F, Bytes.le16(1) + [UInt8](repeating: 0, count: 52))]
        #expect(throws: NativeBankFileError.lockedWorkbook) { try Self.table(locked) }
        #expect(throws: NativeBankFileError.lockedWorkbook) {
            try NativeXLSReader.read(
                Bytes.compoundFile(name: "EncryptedPackage", stream: [UInt8](repeating: 1, count: 4_200)))
        }
        var biff5 = BIFFWorkbook(sheets: [.init(name: "Data", cells: [BIFF.label(0, 0, "A"), BIFF.label(0, 1, "B")])])
        biff5.version = 0x0500
        #expect(throws: NativeBankFileError.unreadable) { try Self.table(biff5) }
        // BIFF5 files name the stream "Book"; only a BIFF8 "Workbook" stream is read.
        #expect(throws: NativeBankFileError.unreadable) {
            try NativeXLSReader.read(Bytes.compoundFile(name: "Book", stream: BIFFWorkbook().stream()))
        }
        let single = BIFFWorkbook(sheets: [.init(name: "Note", cells: [BIFF.label(0, 0, "Only a title")])])
        #expect(throws: NativeBankFileError.empty) { try Self.table(single) }
    }
}
