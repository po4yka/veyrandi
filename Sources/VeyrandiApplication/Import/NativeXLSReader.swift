public import Foundation

/// Reads a BIFF8 workbook (Excel 97 to 2003): visible worksheets, shared strings, numbers, RK values, cached formula
/// results, and date formats. A workbook with a FILEPASS record is locked; an older BIFF5 file is unreadable.
public enum NativeXLSReader {
    public static func read(_ data: Data) throws -> NativeBankFileTable {
        let file = try NativeCompoundFile(data)
        if file.hasStream("EncryptionInfo") || file.hasStream("EncryptedPackage") {
            throw NativeBankFileError.lockedWorkbook
        }
        guard let stream = try file.stream("Workbook") else { throw NativeBankFileError.unreadable }
        let records = try NativeBIFFRecords.split(stream)
        let globals = try NativeBIFFGlobals(records)
        var index: [Int: Int] = [:]
        for (place, record) in records.enumerated() { index[record.offset] = place }
        var sheets: [NativeBankFileSheet] = []
        var formulas = 0
        var budget = NativeWorkbookGrid.maximumCells
        var read: Set<Int> = []
        for sheet in globals.sheets {
            // A list entry that names a position again is the same sheet; it is read once.
            guard let first = index[sheet.position], read.insert(first).inserted else { continue }
            guard read.count <= NativeWorkbookGrid.maximumSheets else { throw NativeBankFileError.unreadable }
            let cells = NativeBIFFSheet.cells(records[first...], globals: globals)
            formulas += cells.formulas
            if let value = NativeWorkbookGrid.sheet(
                name: sheet.name, cells: cells.grid, base1904: globals.base1904, budget: &budget)
            {
                sheets.append(value)
            }
        }
        guard !sheets.isEmpty else { throw NativeBankFileError.empty }
        return try NativeBankFileTable(format: .xls, sheets: sheets, formulaCount: formulas)
    }
}

struct NativeBIFFRecord {
    let offset: Int
    let type: UInt16
    let data: [UInt8]
}

enum NativeBIFFRecords {
    /// A file inside the size limit holds fewer records with content than this. A stream of empty records would
    /// otherwise take many times its size in memory.
    static let maximumRecords = 4_000_000

    static func split(_ stream: [UInt8], limit: Int = maximumRecords) throws -> [NativeBIFFRecord] {
        var records: [NativeBIFFRecord] = []
        var offset = 0
        while offset + 4 <= stream.count {
            guard records.count < limit else { throw NativeBankFileError.unreadable }
            let type = NativeZipArchive.u16(stream, offset)
            let length = Int(NativeZipArchive.u16(stream, offset + 2))
            guard offset + 4 + length <= stream.count else { break }
            records.append(.init(offset: offset, type: type, data: Array(stream[(offset + 4)..<(offset + 4 + length)])))
            offset += 4 + length
        }
        return records
    }
}

/// Reads the bytes of a record and its CONTINUE records as one sequence. Unicode character runs that cross into a
/// CONTINUE record start again with a new option byte there.
struct NativeBIFFReader {
    private let segments: [[UInt8]]
    private var segment = 0
    private var offset = 0

    init(_ segments: [[UInt8]]) { self.segments = segments }

    var isAtEnd: Bool {
        var index = segment
        var position = offset
        while index < segments.count, position >= segments[index].count { index += 1; position = 0 }
        return index >= segments.count
    }

    mutating func byte() -> UInt8? {
        while segment < segments.count, offset >= segments[segment].count { segment += 1; offset = 0 }
        guard segment < segments.count else { return nil }
        defer { offset += 1 }
        return segments[segment][offset]
    }

    mutating func u16() -> Int? {
        guard let low = byte(), let high = byte() else { return nil }
        return Int(low) | Int(high) << 8
    }

    mutating func u32() -> Int? {
        guard let low = u16(), let high = u16() else { return nil }
        return low | high << 16
    }

    /// Moves past `count` bytes, or to the end of the record and its continuations.
    mutating func skip(_ count: Int) {
        var remaining = max(0, count)
        while remaining > 0, segment < segments.count {
            let available = segments[segment].count - offset
            if remaining < available {
                offset += remaining
                return
            }
            remaining -= available
            segment += 1
            offset = 0
        }
    }

    /// An XLUnicodeString body after its length: the option byte, the run and extension counts, the characters,
    /// then the skipped rich-text runs and phonetic block.
    mutating func string(count: Int) -> String? {
        guard let options = byte() else { return nil }
        let runs = options & 0x08 != 0 ? (u16() ?? 0) : 0
        let extended = options & 0x04 != 0 ? (u32() ?? 0) : 0
        var wide = options & 0x01 != 0
        var units: [UInt16] = []
        while units.count < count {
            if segment < segments.count, offset >= segments[segment].count {
                segment += 1; offset = 0
                guard let flag = byte() else { return nil }
                wide = flag & 0x01 != 0
            }
            if wide {
                guard let unit = u16() else { return nil }
                units.append(UInt16(unit))
            } else {
                guard let unit = byte() else { return nil }
                units.append(UInt16(unit))
            }
        }
        skip(runs * 4 + extended)
        return String(decoding: units, as: UTF16.self)
    }
}
