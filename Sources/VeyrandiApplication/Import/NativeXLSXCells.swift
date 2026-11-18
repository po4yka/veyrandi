import Foundation

extension NativeXLSXParts {
    struct Cells {
        var grid: [Int: [Int: NativeWorkbookCell]] = [:]
        var formulas = 0
    }

    private struct Pending {
        var reference = ""
        var type = "n"
        var style = 0
        var value = ""
        var hasFormula = false

        init(_ attributes: [String: String]) {
            reference = attributes["r"] ?? ""
            type = attributes["t"] ?? "n"
            style = attributes["s"].flatMap(Int.init) ?? 0
        }
    }

    /// The cells of one sheet part, or nil for a sheet with more rows than the import reads. The part is read as a
    /// stream and the read stops at the row limit, so a large sheet never fills memory first. Cells past the
    /// column limit are not kept.
    static func cells(_ part: Data, strings: [String], dateStyles: Set<Int>) throws -> Cells? {
        try cells(InputStream(data: part), strings: strings, dateStyles: dateStyles)
    }

    static func cells(_ part: InputStream, strings: [String], dateStyles: Set<Int>) throws -> Cells? {
        var parser = SheetParser(strings: strings, dateStyles: dateStyles)
        try NativeXMLEvents.read(part) { event in
            parser.read(event)
            return parser.result.grid.count <= NativeWorkbookGrid.maximumRows
        }
        return parser.result.grid.count <= NativeWorkbookGrid.maximumRows ? parser.result : nil
    }

    private struct SheetParser {
        let strings: [String]
        let dateStyles: Set<Int>
        var result = Cells()
        var pending: Pending?
        var collecting = false
        var nextRow = 0
        /// The column of a cell that has no reference: the one after the cell before it.
        var nextColumn = 0

        mutating func read(_ event: NativeXMLEvent) {
            switch event {
            case .start("row", let attributes):
                nextColumn = 0
                if let number = attributes["r"].flatMap(Int.init), (1...1_048_576).contains(number) {
                    nextRow = number - 1
                }
            case .end("row"): nextRow += 1
            case .start("c", let attributes): pending = Pending(attributes)
            case .start("f", _): pending?.hasFormula = true
            case .start("v", _), .start("t", _): collecting = pending != nil
            case .end("v"), .end("t"): collecting = false
            case .text(let value) where collecting: pending?.value += value
            case .end("c"): finishCell()
            default: break
            }
        }

        private mutating func finishCell() {
            defer { pending = nil }
            guard let cell = pending else { return }
            // The reference is optional in the format. A writer that leaves it out lists the cells in order.
            let listed: (row: Int, column: Int)? = (nextRow, nextColumn)
            guard let place = cell.reference.isEmpty ? listed : NativeXLSXParts.position(cell.reference, row: nextRow)
            else { return }
            nextColumn = place.column + 1
            guard place.column < NativeWorkbookGrid.maximumColumns,
                let value = NativeXLSXParts.value(cell, strings: strings, dateStyles: dateStyles)
            else { return }
            result.grid[place.row, default: [:]][place.column] = value
            if cell.hasFormula { result.formulas += 1 }
        }
    }

    private static func value(_ cell: Pending, strings: [String], dateStyles: Set<Int>) -> NativeWorkbookCell? {
        switch cell.type {
        case "s":
            guard let index = Int(cell.value), strings.indices.contains(index) else { return nil }
            return .text(strings[index])
        case "str", "inlineStr": return cell.value.isEmpty ? nil : .text(cell.value)
        case "b": return .bool(cell.value == "1")
        case "e": return nil
        case "d":
            // An ISO 8601 date cell: the day is the first ten characters, and a time of day is dropped.
            let text = cell.value.trimmingCharacters(in: .whitespaces)
            let day = String(text.prefix(10))
            if text.isEmpty { return nil }
            return .text(NativeImportValues.date(day, format: "yyyy-MM-dd") == nil ? text : day)
        default:
            guard let number = Double(cell.value.trimmingCharacters(in: .whitespaces)) else { return nil }
            return dateStyles.contains(cell.style) ? .date(number) : .number(number)
        }
    }

    /// `B12` is row 11, column 1 (zero-based). A reference with letters only takes the current row.
    static func position(_ reference: String, row: Int) -> (row: Int, column: Int)? {
        var column = 0
        var digits = ""
        for character in reference.uppercased() {
            if let ascii = character.asciiValue, (65...90).contains(ascii), digits.isEmpty {
                column = column * 26 + Int(ascii - 64)
                guard column <= 16_384 else { return nil }
            } else if character.isNumber {
                digits.append(character)
            } else {
                return nil
            }
        }
        guard column > 0, digits.count <= 7 else { return nil }
        let number = digits.isEmpty ? row + 1 : Int(digits) ?? 0
        guard (1...1_048_576).contains(number) else { return nil }
        return (number - 1, column - 1)
    }
}
