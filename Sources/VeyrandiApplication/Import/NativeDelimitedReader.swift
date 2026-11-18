public import Foundation

/// Reads CSV, TSV, TAB, and TXT tables. The delimiter is the one that gives the highest column count that the first
/// five lines share; a quoted field can hold the delimiter, a doubled quote, and a line break.
public enum NativeDelimitedReader {
    static let delimiters: [Character] = ["\t", ";", "|", ","]

    public static func read(
        _ data: Data, name: String, encoding: NativeTextEncoding? = nil
    ) throws -> NativeBankFileTable {
        let (text, encoding) = try decode(data, encoding: encoding)
        let delimiter = sniff(text)
        let records = split(text, delimiter: delimiter).filter { row in
            row.contains { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        }
        guard let header = records.first, records.count > 1 else { throw NativeBankFileError.empty }
        let headers = NativeTableHeaders.names(header)
        let sheet = try NativeBankFileSheet(name: name, headers: headers, rows: Array(records.dropFirst()))
        return try NativeBankFileTable(format: .delimited, sheets: [sheet], encoding: encoding)
    }

    /// The text in the chosen character set, or in the most likely one when the person chose none. Bytes that fit
    /// no offered character set, or that do not fit the chosen one, are not a table.
    static func decode(
        _ data: Data, encoding: NativeTextEncoding? = nil
    ) throws -> (text: String, encoding: NativeTextEncoding) {
        let choices = NativeTextEncoding.choices(for: data)
        guard let encoding = encoding ?? choices.first, choices.contains(encoding), let text = encoding.text(data)
        else { throw NativeBankFileError.unreadable }
        return (text, encoding)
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
