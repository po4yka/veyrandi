public import Foundation

/// Reads an Office Open XML workbook: every visible sheet with a table, typed cells, shared and inline strings,
/// date formats, and a formula as its cached value. A password-protected workbook is an OLE file, not a ZIP archive.
/// Each part inflates as a stream into the XML parser, so the reader holds the file, the buffer of the parser, the
/// shared strings, and the cells inside the row and column limits, and never an inflated part.
public enum NativeXLSXReader {
    public static func read(_ data: Data) throws -> NativeBankFileTable {
        if NativeCompoundFile.isCompoundFile(data) { throw NativeBankFileError.lockedWorkbook }
        let zip = try NativeZipArchive(data)
        var book = NativeXLSXParts.Book()
        guard try events(zip, "xl/workbook.xml", each: { book.read($0) }) else { throw NativeBankFileError.unreadable }
        var targets: [String: String] = [:]
        _ = try events(zip, "xl/_rels/workbook.xml.rels") { event in
            if case .start("Relationship", let attributes) = event, let id = attributes["Id"] {
                targets[id] = attributes["Target"]
            }
        }
        let strings = try zip.stream("xl/sharedStrings.xml").map { try NativeXLSXParts.sharedStrings($0) } ?? []
        var styles = NativeXLSXParts.DateStyles()
        _ = try events(zip, "xl/styles.xml") { styles.read($0) }
        let dateStyles = styles.indexes
        var sheets: [NativeBankFileSheet] = []
        var formulas = 0
        var budget = NativeWorkbookGrid.maximumCells
        var read: Set<String> = []
        for sheet in book.sheets {
            // A list entry that names a part again is the same sheet; it is read once.
            guard let target = targets[sheet.relationship], read.insert(path(target)).inserted else { continue }
            guard read.count <= NativeWorkbookGrid.maximumSheets else { throw NativeBankFileError.unreadable }
            guard let part = try zip.stream(path(target)) else { continue }
            guard let cells = try NativeXLSXParts.cells(part, strings: strings, dateStyles: dateStyles) else {
                continue
            }
            formulas += cells.formulas
            if let value = NativeWorkbookGrid.sheet(
                name: sheet.name, cells: cells.grid, base1904: book.base1904, budget: &budget)
            {
                sheets.append(value)
            }
        }
        guard !sheets.isEmpty else { throw NativeBankFileError.empty }
        return try NativeBankFileTable(format: .xlsx, sheets: sheets, formulaCount: formulas)
    }

    static func path(_ target: String) -> String {
        target.hasPrefix("/") ? String(target.dropFirst()) : "xl/" + target
    }

    /// Gives each event of a part to `each`. False when the archive has no such part.
    private static func events(
        _ zip: NativeZipArchive, _ name: String, each: (NativeXMLEvent) -> Void
    ) throws -> Bool {
        guard let stream = try zip.stream(name) else { return false }
        try NativeXMLEvents.read(stream) { event in
            each(event)
            return true
        }
        return true
    }
}

enum NativeXLSXParts {
    struct Book {
        var sheets: [(name: String, relationship: String)] = []
        var base1904 = false

        mutating func read(_ event: NativeXMLEvent) {
            guard case .start(let name, let attributes) = event else { return }
            if name == "workbookPr", let flag = attributes["date1904"] { base1904 = flag == "1" || flag == "true" }
            guard name == "sheet", attributes["state"] == nil || attributes["state"] == "visible",
                let title = attributes["name"],
                let id = attributes.first(where: { NativeXMLEvents.local($0.key) == "id" })?.value
            else { return }
            sheets.append((title, id))
        }
    }

    /// Each `si` item joins its `t` runs; phonetic runs (`rPh`) are left out.
    static func sharedStrings(_ part: InputStream) throws -> [String] {
        var result: [String] = []
        var current = ""
        var inText = false
        var phonetic = false
        try NativeXMLEvents.read(part) { event in
            switch event {
            case .start("si", _): current = ""
            case .end("si"): result.append(current)
            case .start("rPh", _): phonetic = true
            case .end("rPh"): phonetic = false
            case .start("t", _): inText = true
            case .end("t"): inText = false
            case .text(let value) where inText && !phonetic: current += value
            default: break
            }
            return true
        }
        return result
    }

    /// The cell style indexes whose number format is a date.
    struct DateStyles {
        private var codes: [Int: String] = [:]
        private var formats: [Int] = []
        private var inCellStyles = false

        mutating func read(_ event: NativeXMLEvent) {
            switch event {
            case .start("numFmt", let attributes):
                if let id = attributes["numFmtId"].flatMap(Int.init) { codes[id] = attributes["formatCode"] }
            case .start("cellXfs", _): inCellStyles = true
            case .end("cellXfs"): inCellStyles = false
            case .start("xf", let attributes) where inCellStyles:
                formats.append(attributes["numFmtId"].flatMap(Int.init) ?? 0)
            default: break
            }
        }

        var indexes: Set<Int> {
            Set(formats.indices.filter { NativeWorkbookCell.isDateFormat(id: formats[$0], code: codes[formats[$0]]) })
        }
    }
}
