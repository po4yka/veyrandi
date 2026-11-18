public import Foundation

/// Reads an Office Open XML workbook: every visible sheet with a table, typed cells, shared and inline strings,
/// date formats, and a formula as its cached value. A password-protected workbook is an OLE file, not a ZIP archive.
public enum NativeXLSXReader {
    public static func read(_ data: Data) throws -> NativeBankFileTable {
        if NativeCompoundFile.isCompoundFile(data) { throw NativeBankFileError.lockedWorkbook }
        let zip = try NativeZipArchive(data)
        guard let workbook = try zip.data("xl/workbook.xml") else { throw NativeBankFileError.unreadable }
        let book = try NativeXLSXParts.workbook(NativeXMLEvents.read(workbook))
        let targets =
            try zip.data("xl/_rels/workbook.xml.rels").map {
                NativeXLSXParts.relationships(try NativeXMLEvents.read($0))
            } ?? [:]
        let strings =
            try zip.data("xl/sharedStrings.xml").map { try NativeXLSXParts.sharedStrings($0) } ?? []
        let dateStyles =
            try zip.data("xl/styles.xml").map {
                NativeXLSXParts.dateStyles(try NativeXMLEvents.read($0))
            } ?? []
        var sheets: [NativeBankFileSheet] = []
        var formulas = 0
        for sheet in book.sheets {
            guard let target = targets[sheet.relationship],
                let part = try zip.data(path(target))
            else { continue }
            guard let cells = try NativeXLSXParts.cells(part, strings: strings, dateStyles: dateStyles) else {
                continue
            }
            formulas += cells.formulas
            if let value = NativeWorkbookGrid.sheet(name: sheet.name, cells: cells.grid, base1904: book.base1904) {
                sheets.append(value)
            }
        }
        guard !sheets.isEmpty else { throw NativeBankFileError.empty }
        return try NativeBankFileTable(format: .xlsx, sheets: sheets, formulaCount: formulas)
    }

    static func path(_ target: String) -> String {
        target.hasPrefix("/") ? String(target.dropFirst()) : "xl/" + target
    }
}

enum NativeXLSXParts {
    struct Book {
        var sheets: [(name: String, relationship: String)] = []
        var base1904 = false
    }

    static func workbook(_ events: [NativeXMLEvent]) -> Book {
        var book = Book()
        for case .start(let name, let attributes) in events {
            if name == "workbookPr", let flag = attributes["date1904"] { book.base1904 = flag == "1" || flag == "true" }
            guard name == "sheet", attributes["state"] == nil || attributes["state"] == "visible",
                let title = attributes["name"],
                let id = attributes.first(where: { NativeXMLEvents.local($0.key) == "id" })?.value
            else { continue }
            book.sheets.append((title, id))
        }
        return book
    }

    static func relationships(_ events: [NativeXMLEvent]) -> [String: String] {
        var result: [String: String] = [:]
        for case .start("Relationship", let attributes) in events {
            if let id = attributes["Id"], let target = attributes["Target"] { result[id] = target }
        }
        return result
    }

    /// Each `si` item joins its `t` runs; phonetic runs (`rPh`) are left out.
    static func sharedStrings(_ part: Data) throws -> [String] {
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
    static func dateStyles(_ events: [NativeXMLEvent]) -> Set<Int> {
        var codes: [Int: String] = [:]
        var formats: [Int] = []
        var inCellStyles = false
        for event in events {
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
        return Set(
            formats.indices.filter { NativeWorkbookCell.isDateFormat(id: formats[$0], code: codes[formats[$0]]) })
    }
}
