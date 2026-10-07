import Foundation
import VeyrandiCore

extension FXNormalization {
    func treasury(_ data: Data, mappings: [String: String]) throws -> FXTable {
        var parser = try FXJSONParser(data: data, source: source)
        let root = try parser.parse()
        var rows: [FXObservation] = [], unmapped: [FXUnmappedCurrency] = []
        let mapping = try Self.treasuryMapping(overrides: mappings)
        for item in try root.required("data").array {
            let identifier = try item.required("country_currency_desc").text
            let date = try FXDateText.parse(item.required("record_date").text)
            // A row that is only kept as evidence must not fail the read, so the rate is checked after the mapping.
            let usable = (try? FXNumeric.decimal(item.required("exchange_rate").text)).flatMap {
                $0.isPositive ? $0 : nil
            }
            guard let code = mapping(identifier, date) else {
                unmapped.append(
                    FXUnmappedCurrency(
                        identifier: identifier, reason: "Explicit ISO mapping required",
                        value: usable, date: date))
                continue
            }
            guard let value = usable else { throw FXError.invalidResponse }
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

    /// The default labels and the first day each one means that currency. The caller's mappings win on every date.
    /// Fiscal Data reused "Turkey-Lira" for the old lira until 2007 and the new lira from 2015, so only the later
    /// period maps to TRY.
    private static func treasuryMapping(overrides: [String: String]) throws -> (String, FinancialDate) -> String? {
        let newLira = try FinancialDate(year: 2015, month: 1, day: 1)
        let defaults: [String: (code: String, since: FinancialDate?)] = [
            "Euro Zone-Euro": ("EUR", nil), "Georgia-Lari": ("GEL", nil), "Russia-Ruble": ("RUB", nil),
            "Japan-Yen": ("JPY", nil), "Canada-Dollar": ("CAD", nil), "United Kingdom-Pound": ("GBP", nil),
            "Switzerland-Franc": ("CHF", nil), "Australia-Dollar": ("AUD", nil), "China-Renminbi": ("CNY", nil),
            "New Zealand-Dollar": ("NZD", nil), "India-Rupee": ("INR", nil), "Turkey-Lira": ("TRY", newLira),
        ]
        return { identifier, date in
            if let custom = overrides[identifier] { return custom }
            guard let entry = defaults[identifier], entry.since.map({ date >= $0 }) ?? true else { return nil }
            return entry.code
        }
    }
}
