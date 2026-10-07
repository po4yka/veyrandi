import Foundation
import VeyrandiApplication
import VeyrandiCore

extension FXNormalization {
    func json(_ data: Data) throws -> FXTable {
        var parser = try FXJSONParser(data: data, source: source)
        let root = try parser.parse()
        try providerError(root)
        switch source {
        case .nbg: return try nbg(root)
        case .frankfurter: return try frankfurter(root)
        case .currencyAPI: return try currencyAPI(root)
        case .exchangeRateHost: return try exchangeHost(root)
        case .tbc: return try tbc(root)
        case .exchangeRatePaid where requestedDate != nil: return try history(root)
        default: return try standard(root)
        }
    }
    private func providerError(_ root: FXJSON) throws {
        let hasError: Bool
        switch root["error"] {
        case nil, .null?, .flag(false)?: hasError = false
        default: hasError = true
        }
        if hasError || root["success"]?.bool == false || (try? root["result"]?.text) == "error" {
            let identifier =
                (try? root["error-type"]?.text) ?? (try? root["error"]?["code"]?.text) ?? (try? root["status"]?.text)
                ?? ""
            if ["invalid-key", "inactive-account", "101", "102", "401"].contains(identifier) {
                throw FXError.unauthorized
            }
            if ["quota-reached", "104", "429"].contains(identifier) { throw FXError.quotaExceeded }
            if ["unsupported-code", "plan-upgrade-required"].contains(identifier) { throw FXError.unsupported }
            if identifier == "no-data-available" { throw FXError.unavailable }
            throw FXError.invalidResponse
        }
    }
    private func standard(_ root: FXJSON) throws -> FXTable {
        let instant = try stamp(root["time_last_update_unix"] ?? root.required("timestamp"))
        let date = try FXDateText.day(instant)
        try requireNotAfterRequestedDay(date)
        let rows = try indicativeRows(
            root, date: date, publication: FXPublication(instant: instant, dateRole: .observation))
        let next = try root["time_next_update_unix"].flatMap { value -> Date? in
            if case .null = value { return nil }
            return try stamp(value)
        }
        return try table(rows, next: next)
    }
    /// The ExchangeRate-API historical response has no timestamp. The day is in `year`, `month` and `day`, and it
    /// must be the requested day.
    private func history(_ root: FXJSON) throws -> FXTable {
        let parts = try ["year", "month", "day"].map { key in
            guard let value = try Int(root.required(key).text) else { throw FXError.invalidResponse }
            return value
        }
        guard let requestedDate, let date = try? FinancialDate(year: parts[0], month: parts[1], day: parts[2]),
            date == requestedDate
        else { throw FXError.invalidResponse }
        return try table(try indicativeRows(root, date: date, publication: FXPublication(dateRole: .observation)))
    }
    private func indicativeRows(_ root: FXJSON, date: FinancialDate, publication: FXPublication) throws
        -> [FXObservation]
    {
        let base = try (root["base_code"] ?? root.required("base")).text
        let values = try (root["conversion_rates"] ?? root.required("rates")).object
        var rows: [FXObservation] = []
        for (code, value) in values {
            if let quote = try quote(base: base, code: code, value: value.text) {
                rows.append(try row(quote, date: date, kind: .indicativeMidpoint, publication: publication))
            }
        }
        return rows
    }
    private func nbg(_ root: FXJSON) throws -> FXTable {
        var rows: [FXObservation] = []
        for batch in try root.array {
            for item in try batch.required("currencies").array {
                let code = try item.required("code").text
                let date = try FXDateText.parse((item["validFromDate"] ?? batch.required("date")).text)
                let normalized = try quote(
                    base: code, code: "GEL", value: item.required("rate").text,
                    nominal: item.required("quantity").text)
                if let quote = normalized {
                    rows.append(
                        try row(
                            quote, date: date, kind: .officialReference,
                            publication: FXPublication(rawDate: try item["date"]?.textOrNil)))
                }
            }
        }
        return try table(rows)
    }
    private func frankfurter(_ root: FXJSON) throws -> FXTable {
        var rows: [FXObservation] = []
        for item in try root.array {
            let base = try item.required("base").text
            guard
                let quote = try quote(
                    base: base, code: item.required("quote").text,
                    value: item.required("rate").text)
            else { continue }
            let contributors = try (item["providers"]?.array ?? []).map { item in
                try FXContributor(
                    provider: item.required("key").text,
                    date: FXDateText.parse(item.required("date").text),
                    rate: FXNumeric.decimal(item.required("rate").text),
                    excluded: item["excluded"]?.bool ?? false)
            }
            let provider: String
            let kind: FXRateKind
            if case .provider(let name) = query.variant {
                provider = name.uppercased(); kind = .officialReference
            } else {
                provider = "Frankfurter blend"; kind = .blendedReference
            }
            let evidence = try FXEvidence(
                provider: provider, referenceDate: FXDateText.parse(item.required("date").text),
                kind: kind, publication: FXPublication(dateRole: .observation), contributors: contributors)
            rows.append(FXObservation(source: source, quote: quote, evidence: evidence))
        }
        return try table(rows)
    }
    private func currencyAPI(_ root: FXJSON) throws -> FXTable {
        let instant = try FXDateText.timestamp(root.required("meta").required("last_updated_at").text)
        try requireNotAfterRequestedDay(FXDateText.day(instant))
        var rows: [FXObservation] = []
        for (code, item) in try root.required("data").object {
            if let quote = try quote(base: "USD", code: code, value: item.required("value").text) {
                rows.append(
                    try row(
                        quote, date: FXDateText.day(instant), kind: .unspecified,
                        publication: FXPublication(instant: instant, dateRole: .observation)))
            }
        }
        return try table(rows)
    }
    private func exchangeHost(_ root: FXJSON) throws -> FXTable {
        let base = try root.required("source").text
        let instant = try stamp(root.required("timestamp"))
        try requireNotAfterRequestedDay(FXDateText.day(instant))
        var rows: [FXObservation] = []
        for (pair, value) in try root.required("quotes").object {
            guard pair.count == 6, pair.hasPrefix(base) else { throw FXError.invalidResponse }
            if let quote = try quote(base: base, code: String(pair.suffix(3)), value: value.text) {
                rows.append(
                    try row(
                        quote, date: FXDateText.day(instant), kind: .indicativeMidpoint,
                        publication: FXPublication(instant: instant, dateRole: .observation)))
            }
        }
        return try table(rows)
    }
    private func tbc(_ root: FXJSON) throws -> FXTable {
        let date = try requestedDate ?? FXDateText.day(retrievedAt)
        if query.variant == .tbcOfficial {
            let items = try root.array
            return try table(
                items.compactMap { item in
                    let code = try item.required("currency").text.uppercased()
                    guard let quote = try quote(base: code, code: "GEL", value: item.required("value").text) else {
                        return nil
                    }
                    return try row(
                        quote, date: date, kind: .officialReference,
                        publication: FXPublication(
                            rawDate: "effective date unavailable; requested or retrieval observation day",
                            dateRole: .observation))
                })
        }
        if let base = root["base"], try base.text.uppercased() != "GEL" { throw FXError.invalidResponse }
        var rows: [FXObservation] = []
        for item in try root.required("commercialRatesList").array {
            let code = try item.required("currency").text.uppercased()
            for (field, kind) in [("buy", FXRateKind.bankBuy), ("sell", FXRateKind.bankSell)] {
                if let quote = try quote(base: code, code: "GEL", value: item.required(field).text) {
                    rows.append(
                        try row(
                            quote, date: date, kind: kind,
                            publication: FXPublication(rawDate: "publication date not supplied", dateRole: .observation)
                        ))
                }
            }
        }
        return try table(rows)
    }
}
