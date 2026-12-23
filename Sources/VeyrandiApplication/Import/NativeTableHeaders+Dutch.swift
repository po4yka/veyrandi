extension NativeTableHeaders {
    static func signedByDutchDirection(_ rows: [[String]], headers: [String]) -> ([String], [[String]]) {
        let keys = headers.map { NativeImportValues.key($0) }
        guard let direction = keys.firstIndex(where: ["af bij", "af/bij"].contains),
            let amount = keys.firstIndex(where: { $0.hasPrefix("bedrag") })
        else { return (headers, rows) }
        let signed = rows.map { row in
            var row = Array(row.prefix(headers.count)) + Array(repeating: "", count: max(0, headers.count - row.count))
            switch NativeImportValues.key(row[direction]) {
            case "af": row[amount] = "-" + row[amount]
            case "bij": break
            default: row[amount] = ""
            }
            return row
        }
        return (headers, signed)
    }
}
