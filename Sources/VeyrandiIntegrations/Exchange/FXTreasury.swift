import Foundation
import VeyrandiCore

extension FXNormalization {
    func treasury(_ data: Data, mappings: [String: String]) throws -> FXTable {
        var parser = try FXJSONParser(data: data, source: source)
        let root = try parser.parse()
        var rows: [FXObservation] = [], unmapped: [FXUnmappedCurrency] = []
        let defaults = [
            "Euro Zone-Euro": "EUR", "Georgia-Lari": "GEL", "Russia-Ruble": "RUB",
            "Japan-Yen": "JPY", "Canada-Dollar": "CAD", "United Kingdom-Pound": "GBP",
            "Switzerland-Franc": "CHF", "Australia-Dollar": "AUD", "China-Renminbi": "CNY",
            "New Zealand-Dollar": "NZD", "India-Rupee": "INR", "Turkey-Lira": "TRY",
        ]
        let mapping = defaults.merging(mappings) { _, custom in custom }
        for item in try root.required("data").array {
            let identifier = try item.required("country_currency_desc").text
            let date = try FXDateText.parse(item.required("record_date").text)
            let value = try FXNumeric.decimal(item.required("exchange_rate").text)
            guard value.isPositive else { throw FXError.invalidResponse }
            guard let code = mapping[identifier] else {
                unmapped.append(
                    FXUnmappedCurrency(
                        identifier: identifier, reason: "Explicit ISO mapping required",
                        value: value, date: date))
                continue
            }
            if let quote = try quote(base: "USD", code: code, value: value.canonicalString) {
                let publication = try FXPublication(rawDate: item["effective_date"]?.text, dateRole: .reporting)
                rows.append(
                    try row(
                        quote, date: date, kind: .reporting, provider: "US Treasury",
                        publication: publication))
            }
        }
        return try table(rows, unmapped: unmapped)
    }
}
