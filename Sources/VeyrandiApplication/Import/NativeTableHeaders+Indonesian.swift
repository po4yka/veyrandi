import Foundation

extension NativeTableHeaders {
    private static let debitHeadings = ["debet", "debit", "mutasi debet", "mutasi debit"]
    private static let creditHeadings = ["kredit", "mutasi kredit"]
    private static let directions = ["db", "cr", "debet", "kredit"]

    static func signedByIndonesianColumns(_ rows: [[String]], headers: [String]) -> ([String], [[String]]) {
        let names = headers.map { NativeImportValues.key($0).trimmingCharacters(in: .whitespaces) }
        let padded = rows.map { row in
            Array(row.prefix(headers.count)) + Array(repeating: "", count: max(0, headers.count - row.count))
        }
        if let debit = names.firstIndex(where: debitHeadings.contains),
            let credit = names.firstIndex(where: creditHeadings.contains)
        {
            let joined = padded.map { row in
                let spent = row[debit].contains(where: "123456789".contains)
                return row + [spent ? "-" + row[debit] : row[credit]]
            }
            return (headers + ["Jumlah"], joined)
        }
        let amounts = keys.first { $0.0 == .amount }?.1 ?? []
        guard let amount = names.firstIndex(where: amounts.contains),
            let direction = headers.indices.first(where: { column in
                let marks = padded.map { $0[column].trimmingCharacters(in: .whitespaces).lowercased() }
                    .filter { !$0.isEmpty }
                return !marks.isEmpty && marks.allSatisfy(directions.contains)
            })
        else { return (headers, rows) }
        let signed = padded.map { row in
            var row = row
            let mark = row[direction].trimmingCharacters(in: .whitespaces).lowercased()
            if ["db", "debet"].contains(mark) { row[amount] = "-" + row[amount] }
            return row
        }
        return (headers, signed)
    }
}
