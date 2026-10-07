import Foundation
import VeyrandiCore

struct FXCSV {
    private static let maximumFieldBytes = 100_000
    private static let maximumRows = 100_000

    /// Scans UTF-8 bytes once. The delimiters are ASCII, so a byte scan is exact, and each field is decoded when it closes.
    static func parse(_ data: Data, source: FXSource) throws -> [[String]] {
        guard data.count <= FXResponseLimit.bytes(for: source) else { throw FXError.responseTooLarge }
        guard let text = String(data: data, encoding: .utf8) else { throw FXError.invalidResponse }
        let bytes = Array(text.utf8)
        let quote = UInt8(ascii: "\""), comma = UInt8(ascii: ","), newline = UInt8(ascii: "\n"),
            carriage = UInt8(ascii: "\r")
        var rows: [[String]] = [], row: [String] = [], field: [UInt8] = []
        var quoted = false, index = 0
        func close() { row.append(String(decoding: field, as: UTF8.self)); field.removeAll(keepingCapacity: true) }
        while index < bytes.count {
            let byte = bytes[index]
            if byte == quote {
                if quoted, index + 1 < bytes.count, bytes[index + 1] == quote {
                    field.append(byte); index += 1
                } else {
                    quoted.toggle()
                }
            } else if !quoted, byte == comma {
                close()
            } else if !quoted, byte == newline {
                close(); rows.append(row); row = []
            } else if !quoted, byte == carriage {
            } else {
                field.append(byte)
            }
            guard field.count <= maximumFieldBytes, rows.count <= maximumRows else { throw FXError.resourceLimit }
            index += 1
        }
        guard !quoted else { throw FXError.invalidResponse }
        if !field.isEmpty || !row.isEmpty { close(); rows.append(row) }
        return rows
    }
}

extension FXNormalization {
    func federalReserve(_ data: Data) throws -> FXTable {
        let csv = try FXCSV.parse(data, source: source)
        guard let codes = csv.first(where: { $0.first == "Currency:" }),
            let identities = csv.first(where: { $0.first == "Unique Identifier:" }), codes.count == identities.count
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
