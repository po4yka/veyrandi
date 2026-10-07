import Foundation
import VeyrandiCore

struct FXCSV {
    static func parse(_ data: Data, source: FXSource) throws -> [[String]] {
        guard data.count <= FXResponseLimit.bytes(for: source) else { throw FXError.responseTooLarge }
        guard let text = String(data: data, encoding: .utf8) else { throw FXError.invalidResponse }
        let chars = Array(text)
        var rows: [[String]] = [], row: [String] = [], field = ""
        var quoted = false, index = 0
        while index < chars.count {
            let char = chars[index]
            if char == "\"" {
                if quoted, index + 1 < chars.count, chars[index + 1] == "\"" {
                    field.append(char); index += 1
                } else {
                    quoted.toggle()
                }
            } else if !quoted, char == "," {
                row.append(field); field = ""
            } else if !quoted, char == "\n" || char == "\r\n" {
                row.append(field); rows.append(row); row = []; field = ""
            } else if !quoted, char == "\r" {
            } else {
                field.append(char)
            }
            guard field.count <= 100_000, rows.count <= 100_000 else { throw FXError.resourceLimit }
            index += 1
        }
        guard !quoted else { throw FXError.invalidResponse }
        if !field.isEmpty || !row.isEmpty { row.append(field); rows.append(row) }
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
