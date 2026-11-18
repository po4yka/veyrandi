/// The workbook globals substream: sheets, shared strings, number formats, cell formats, and the date base.
struct NativeBIFFGlobals {
    var sheets: [(name: String, position: Int)] = []
    var strings: [String] = []
    var formatCodes: [Int: String] = [:]
    var cellFormats: [Int] = []
    var base1904 = false

    init(_ records: [NativeBIFFRecord]) throws {
        guard records.first?.type == 0x0809, NativeZipArchive.u16(records[0].data, 0) == 0x0600 else {
            throw NativeBankFileError.unreadable
        }
        for (index, record) in records.enumerated() {
            if record.type == 0x000A { break }
            try read(record, index: index, records: records)
        }
    }

    private mutating func read(_ record: NativeBIFFRecord, index: Int, records: [NativeBIFFRecord]) throws {
        switch record.type {
        case 0x002F: throw NativeBankFileError.lockedWorkbook
        case 0x0022: base1904 = NativeZipArchive.u16(record.data, 0) == 1
        case 0x0085: addSheet(record.data)
        case 0x041E:
            var reader = NativeBIFFReader([Array(record.data.dropFirst(2))])
            if let count = reader.u16(), let code = reader.string(count: count) {
                formatCodes[Int(NativeZipArchive.u16(record.data, 0))] = code
            }
        case 0x00E0: cellFormats.append(Int(NativeZipArchive.u16(record.data, 2)))
        case 0x00FC: strings = Self.sharedStrings(records, from: index)
        default: break
        }
    }

    private mutating func addSheet(_ data: [UInt8]) {
        guard data.count >= 8, data[4] & 0x03 == 0, data[5] == 0 else { return }
        var reader = NativeBIFFReader([Array(data.dropFirst(7))])
        guard let name = reader.string(count: Int(data[6])) else { return }
        sheets.append((name, Int(NativeZipArchive.u32(data, 0))))
    }

    private static func sharedStrings(_ records: [NativeBIFFRecord], from index: Int) -> [String] {
        var segments = [Array(records[index].data.dropFirst(8))]
        var next = index + 1
        while next < records.count, records[next].type == 0x003C {
            segments.append(records[next].data)
            next += 1
        }
        let total = Int(NativeZipArchive.u32(records[index].data, 4))
        var reader = NativeBIFFReader(segments)
        var strings: [String] = []
        while strings.count < total, !reader.isAtEnd, let count = reader.u16() {
            guard let value = reader.string(count: count) else { break }
            strings.append(value)
        }
        return strings
    }

    func isDate(format index: Int) -> Bool {
        guard cellFormats.indices.contains(index) else { return false }
        let id = cellFormats[index]
        return NativeWorkbookCell.isDateFormat(id: id, code: formatCodes[id])
    }
}

enum NativeBIFFSheet {
    static func cells(
        _ records: ArraySlice<NativeBIFFRecord>, globals: NativeBIFFGlobals
    ) -> NativeXLSXParts.Cells {
        var state = NativeBIFFSheetState(globals: globals)
        for record in records.dropFirst() {
            if record.type == 0x000A { break }
            state.read(record)
        }
        return state.result
    }

    static func double(_ data: [UInt8], _ offset: Int) -> Double {
        let low = UInt64(NativeZipArchive.u32(data, offset))
        let high = UInt64(NativeZipArchive.u32(data, offset + 4))
        return Double(bitPattern: high << 32 | low)
    }

    /// An RK value is a 30-bit integer or the high 30 bits of a double, optionally divided by 100.
    static func rk(_ value: UInt32) -> Double {
        let number: Double =
            value & 0x02 != 0
            ? Double(Int32(bitPattern: value) >> 2)
            : Double(bitPattern: UInt64(value & 0xFFFF_FFFC) << 32)
        return value & 0x01 != 0 ? number / 100 : number
    }
}

/// The cell records of one worksheet substream. A string formula result follows in a STRING record.
struct NativeBIFFSheetState {
    let globals: NativeBIFFGlobals
    var result = NativeXLSXParts.Cells()
    private var pendingFormula: (row: Int, column: Int)?

    init(globals: NativeBIFFGlobals) { self.globals = globals }

    mutating func read(_ record: NativeBIFFRecord) {
        let data = record.data
        switch record.type {
        case 0x00FD:
            let index = Int(NativeZipArchive.u32(data, 6))
            if globals.strings.indices.contains(index) { put(.text(globals.strings[index]), data) }
        case 0x0203: put(number(NativeBIFFSheet.double(data, 6), style: data), data)
        case 0x027E: put(number(NativeBIFFSheet.rk(NativeZipArchive.u32(data, 6)), style: data), data)
        case 0x00BD: multipleRK(data)
        case 0x0204, 0x00D6:
            var reader = NativeBIFFReader([Array(data.dropFirst(8))])
            if let text = reader.string(count: Int(NativeZipArchive.u16(data, 6))) { put(.text(text), data) }
        case 0x0006: formula(data)
        case 0x0207: formulaString(data)
        default: break
        }
    }

    private mutating func put(_ cell: NativeWorkbookCell, _ data: [UInt8]) {
        put(cell, row: Int(NativeZipArchive.u16(data, 0)), column: Int(NativeZipArchive.u16(data, 2)))
    }

    /// A BIFF8 sheet has at most 65,536 rows, which is under the row limit; cells past the column limit are not kept.
    private mutating func put(_ cell: NativeWorkbookCell, row: Int, column: Int) {
        guard column < NativeWorkbookGrid.maximumColumns else { return }
        result.grid[row, default: [:]][column] = cell
    }

    private func number(_ value: Double, style data: [UInt8]) -> NativeWorkbookCell {
        globals.isDate(format: Int(NativeZipArchive.u16(data, 4))) ? .date(value) : .number(value)
    }

    private mutating func multipleRK(_ data: [UInt8]) {
        let row = Int(NativeZipArchive.u16(data, 0))
        let column = Int(NativeZipArchive.u16(data, 2))
        for item in 0..<max(0, (data.count - 6) / 6) {
            let offset = 4 + item * 6
            let style = Int(NativeZipArchive.u16(data, offset))
            let value = NativeBIFFSheet.rk(NativeZipArchive.u32(data, offset + 2))
            put(globals.isDate(format: style) ? .date(value) : .number(value), row: row, column: column + item)
        }
    }

    private mutating func formula(_ data: [UInt8]) {
        result.formulas += 1
        pendingFormula = nil
        guard data.count >= 14, data[12] == 0xFF, data[13] == 0xFF else {
            put(number(NativeBIFFSheet.double(data, 6), style: data), data)
            return
        }
        if data[6] == 0 { pendingFormula = (Int(NativeZipArchive.u16(data, 0)), Int(NativeZipArchive.u16(data, 2))) }
        if data[6] == 1 { put(.bool(data[8] != 0), data) }
    }

    private mutating func formulaString(_ data: [UInt8]) {
        defer { pendingFormula = nil }
        var reader = NativeBIFFReader([Array(data.dropFirst(2))])
        guard let target = pendingFormula, let text = reader.string(count: Int(NativeZipArchive.u16(data, 0))) else {
            return
        }
        put(.text(text), row: target.row, column: target.column)
    }
}
