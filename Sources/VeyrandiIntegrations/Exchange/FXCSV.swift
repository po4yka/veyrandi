import Foundation
import VeyrandiCore

struct FXCSV {
    private static let maximumFieldBytes = 100_000
    private static let maximumRows = 100_000
    private static let quote = UInt8(ascii: "\""), comma = UInt8(ascii: ","), newline = UInt8(ascii: "\n")
    private static let carriage = UInt8(ascii: "\r")

    private var rows: [[String]] = []
    private var row: [String] = []
    private var field: [UInt8] = []

    /// Scans UTF-8 bytes once. The delimiters are ASCII, so a byte scan is exact; each field is decoded as it closes.
    static func parse(_ data: Data, source: FXSource) throws -> [[String]] {
        guard data.count <= FXResponseLimit.bytes(for: source) else { throw FXError.responseTooLarge }
        guard let text = String(data: data, encoding: .utf8) else { throw FXError.invalidResponse }
        let bytes = Array(text.utf8)
        var parser = FXCSV()
        var quoted = false, index = 0
        while index < bytes.count {
            let byte = bytes[index]
            if byte == quote {
                let escaped = quoted && index + 1 < bytes.count && bytes[index + 1] == quote
                if escaped { parser.field.append(byte); index += 1 } else { quoted.toggle() }
            } else if quoted {
                parser.field.append(byte)
            } else {
                try parser.unquoted(byte)
            }
            guard parser.field.count <= maximumFieldBytes, parser.rows.count <= maximumRows else {
                throw FXError.resourceLimit
            }
            index += 1
        }
        guard !quoted else { throw FXError.invalidResponse }
        if !parser.field.isEmpty || !parser.row.isEmpty { try parser.closeField(); parser.rows.append(parser.row) }
        return parser.rows
    }

    private mutating func unquoted(_ byte: UInt8) throws {
        switch byte {
        case Self.comma: try closeField()
        case Self.newline: try closeField(); rows.append(row); row = []
        case Self.carriage: break
        default: field.append(byte)
        }
    }

    private mutating func closeField() throws {
        guard let text = String(validating: field, as: UTF8.self) else { throw FXError.invalidResponse }
        row.append(text); field.removeAll(keepingCapacity: true)
    }
}

extension FXNormalization {
    func federalReserve(_ data: Data) throws -> FXTable {
        let csv = try FXCSV.parse(data, source: source)
        // The live file writes the label as `Unique Identifier: ` with a trailing space.
        func labelled(_ label: String) -> [String]? {
            csv.first { $0.first?.trimmingCharacters(in: .whitespaces) == label }
        }
        guard let codes = labelled("Currency:"), let identities = labelled("Unique Identifier:"),
            codes.count == identities.count
        else {
            throw FXError.invalidResponse
        }
        var rows: [FXObservation] = []
        for row in csv where row.first?.first?.isNumber == true {
            guard row.count == codes.count, let rawDate = row.first else { throw FXError.invalidResponse }
            let date = try FXDateText.parse(rawDate)
            for index in 1..<row.count {
                if ["ND", "NA", "", "."].contains(row[index]) { continue }
                let usdPerForeign = identities[index].contains("RXI$US")
                let base = usdPerForeign ? codes[index] : "USD"
                let destination = usdPerForeign ? "USD" : codes[index]
                if let quote = try quote(base: base, code: destination, value: row[index]) {
                    rows.append(
                        try self.row(
                            quote, date: date, kind: .officialReference,
                            provider: "Federal Reserve H.10",
                            publication: FXPublication(
                                rawDate: rawDate, dateRole: .observation,
                                seriesIdentifier: identities[index])))
                }
            }
        }
        return try table(rows)
    }
}
