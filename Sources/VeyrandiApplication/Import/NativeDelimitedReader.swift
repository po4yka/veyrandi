public import Foundation

/// Reads CSV, TSV, TAB, and TXT tables. The delimiter is the one that gives the highest column count that the first
/// five lines share; a quoted field can hold the delimiter, a doubled quote, and a line break.
public enum NativeDelimitedReader {
    static let delimiters: [Character] = ["\t", ";", "|", ","]

    public static func read(_ data: Data, name: String) throws -> NativeBankFileTable {
        let text = try decode(data)
        let delimiter = sniff(text)
        let records = split(text, delimiter: delimiter).filter { row in
            row.contains { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        }
        guard let header = records.first, records.count > 1 else { throw NativeBankFileError.empty }
        let headers = NativeTableHeaders.names(header)
        let sheet = try NativeBankFileSheet(name: name, headers: headers, rows: Array(records.dropFirst()))
        return try NativeBankFileTable(format: .delimited, sheets: [sheet])
    }

    /// UTF-8 (with or without a byte order mark), UTF-16 with a byte order mark, then Windows-1251 for older bank
    /// exports. Text with a zero byte is not a table.
    static func decode(_ data: Data) throws -> String {
        let wide = data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF])
        if wide, let text = String(data: data, encoding: .utf16) { return text }
        guard !data.contains(0) else { throw NativeBankFileError.unreadable }
        if let text = String(data: data, encoding: .utf8) {
            return text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
        }
        if let text = String(data: data, encoding: .windowsCP1251) { return text }
        throw NativeBankFileError.unreadable
    }

    static func sniff(_ text: String) -> Character {
        let sample = String(text.prefix(65_536))
        var best: (delimiter: Character, count: Int) = (",", 1)
        for delimiter in delimiters {
            var records = split(sample, delimiter: delimiter)
            if sample.count < text.count, records.count > 1 { records.removeLast() }
            let counts = records.filter { $0 != [""] }.prefix(5).map(\.count)
            guard let shared = counts.min(), shared > best.count, Set(counts).count == 1 else { continue }
            best = (delimiter, shared)
        }
        return best.delimiter
    }

    static func split(_ text: String, delimiter: Character) -> [[String]] {
        var records: [[String]] = []
        var record: [String] = []
        var field = ""
        var quoted = false
        var iterator = Array(text).makeIterator()
        var pending: Character?
        while let character = pending ?? iterator.next() {
            pending = nil
            if quoted {
                if character == "\"" {
                    let next = iterator.next()
                    if next == "\"" { field.append("\"") } else { quoted = false; pending = next }
                } else {
                    field.append(character)
                }
            } else if character == "\"" && field.isEmpty {
                quoted = true
            } else if character == delimiter {
                record.append(field)
                field = ""
            } else if character.isNewline {
                record.append(field)
                records.append(record)
                record = []
                field = ""
            } else {
                field.append(character)
            }
        }
        if !field.isEmpty || !record.isEmpty {
            record.append(field)
            records.append(record)
        }
        return records
    }
}

/// Header names that the map step can show: trimmed, never empty, and unique.
enum NativeTableHeaders {
    static func names(_ cells: [String]) -> [String] {
        var seen: Set<String> = []
        return cells.enumerated().map { index, cell in
            let base = cell.trimmingCharacters(in: .whitespacesAndNewlines)
            var name = base.isEmpty ? "Column \(index + 1)" : base
            var suffix = 2
            while seen.contains(name) {
                name = "\(base.isEmpty ? "Column \(index + 1)" : base) \(suffix)"
                suffix += 1
            }
            seen.insert(name)
            return name
        }
    }
}
