import Foundation

/// A typed workbook cell. A number with a date format becomes a date; other numbers keep their typed value.
enum NativeWorkbookCell: Hashable, Sendable {
    case text(String)
    case number(Double)
    case date(Double)
    case bool(Bool)

    /// The text that the map step reads: an ISO date for a date cell, and a plain decimal with a full stop for a
    /// number, so `-25` stays `-25` whatever the cell format shows.
    func text(dateBase1904: Bool) -> String {
        switch self {
        case .text(let value): value
        case .bool(let value): value ? "TRUE" : "FALSE"
        case .number(let value): Self.decimal(value)
        case .date(let serial): Self.isoDate(serial: serial, base1904: dateBase1904) ?? Self.decimal(serial)
        }
    }

    static func decimal(_ value: Double) -> String {
        guard value.isFinite else { return "" }
        if value == value.rounded(), abs(value) < 1e15 { return String(Int64(value)) }
        // A workbook stores binary doubles; 15 significant digits is their exact decimal reach. `%g` writes small
        // values in exponent form, which the amount parser refuses, so the text is expanded to plain digits.
        let text = String(format: "%.15g", value)
        guard text.contains("e") else { return text }
        return NSDecimalNumber(string: text, locale: Locale(identifier: "en_US_POSIX")).stringValue
    }

    /// Excel serial days count from 1899-12-30 (which absorbs the 1900 leap-year error after February 1900) or from
    /// 1904-01-01. The time of day is dropped.
    static func isoDate(serial: Double, base1904: Bool) -> String? {
        guard serial.isFinite, serial >= 1, serial < 2_958_466 else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        guard let utc = TimeZone(identifier: "UTC") else { return nil }
        calendar.timeZone = utc
        let base = DateComponents(year: base1904 ? 1904 : 1899, month: base1904 ? 1 : 12, day: base1904 ? 1 : 30)
        guard let start = calendar.date(from: base),
            let date = calendar.date(byAdding: .day, value: Int(serial.rounded(.down)), to: start)
        else { return nil }
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    /// Built-in date formats of both workbook families, and a custom format code with a day, month, or year part
    /// outside quoted text and brackets.
    static func isDateFormat(id: Int, code: String?) -> Bool {
        if (14...22).contains(id) || (45...47).contains(id) || (27...36).contains(id) || (50...58).contains(id) {
            return true
        }
        guard let code else { return false }
        var plain = ""
        var inQuote = false
        var inBracket = false
        var literal = false
        for character in code {
            // `\d` and `_d` are a literal and a padding character, not a day part.
            if literal { literal = false; continue }
            switch character {
            case "\\" where !inQuote, "_" where !inQuote, "*" where !inQuote: literal = true
            case "\"": inQuote.toggle()
            case "[" where !inQuote: inBracket = true
            case "]" where !inQuote: inBracket = false
            default: if !inQuote && !inBracket { plain.append(character) }
            }
        }
        let lower = plain.lowercased()
        return lower.contains("y") || lower.contains("d")
            || (lower.contains("m") && !lower.contains("h"))
                && !lower.contains("0")
    }
}

/// Builds a sheet from positioned cells. Title rows above the table are skipped: the header is the first row that
/// has the highest count of filled cells among the first twenty rows.
enum NativeWorkbookGrid {
    /// A bank export is far below these limits. The readers apply them while they read: the read of a sheet with
    /// more rows stops at the limit and gives no sheet, and a cell past the column limit is not kept.
    static let maximumRows = 100_000
    static let maximumColumns = 256
    /// A workbook with more sheets is unreadable. A sheet that the list names again is read once.
    static let maximumSheets = 64
    /// The cells of all sheets of one workbook, where each row counts as wide as the widest row of its sheet,
    /// because each row is kept at that width. A sheet that does not fit gives no sheet.
    static let maximumCells = 4_000_000

    static func sheet(
        name: String, cells: [Int: [Int: NativeWorkbookCell]], base1904: Bool, budget: inout Int
    ) -> NativeBankFileSheet? {
        let rowNumbers = cells.keys.sorted()
        guard rowNumbers.count <= maximumRows,
            let width = cells.values.compactMap({ $0.keys.filter { $0 < maximumColumns }.max() }).max().map({ $0 + 1 }),
            rowNumbers.count * width <= budget
        else { return nil }
        budget -= rowNumbers.count * width
        let texts: [(number: Int, cells: [String])] = rowNumbers.map { number in
            let row = cells[number] ?? [:]
            return (number, (0..<width).map { row[$0]?.text(dateBase1904: base1904) ?? "" })
        }
        let filled = texts.map { $0.cells.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.count }
        guard let most = filled.prefix(20).max(), most >= 2,
            let headerIndex = filled.prefix(20).firstIndex(of: most)
        else { return nil }
        let body = texts[(headerIndex + 1)...].filter { row in
            row.cells.contains { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        }
        return try? NativeBankFileSheet(
            name: name, headers: NativeTableHeaders.names(texts[headerIndex].cells),
            rows: body.map(\.cells), rowIDs: body.map { "\(name) row \($0.number + 1)" })
    }
}
