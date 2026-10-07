import Foundation
import VeyrandiApplication
import VeyrandiCore

extension FXProviderClient {
    func request(_ query: FXQuery, span: FXRequestSpan = .latest, page: Int = 1) async throws -> FXHTTPRequest {
        let date = span.anchor
        var parameters: [URLQueryItem] = []
        var headers = ["Accept": "application/json", "User-Agent": "Veyrandi/0.1"]
        let key = try await credential()
        let endpoint = try endpoint(query, date: date, key: key)
        if let date { parameters.append(URLQueryItem(name: dateParameter, value: dateValue(date))) }
        parameters += try extraParameters(span: span, page: page, key: key)
        if source == .currencyAPI || source == .tbc { headers["apikey"] = key }
        if source == .openExchangeRates { headers["Authorization"] = "Token \(key ?? "")" }
        // ExchangeRate-API encodes the historical date in its documented path.
        if source == .exchangeRatePaid || source == .openExchangeRates {
            parameters.removeAll { $0.name == dateParameter }
        }
        var components = URLComponents(string: endpoint)
        if !parameters.isEmpty { components?.queryItems = parameters }
        guard let url = components?.url else { throw FXError.invalidRequest }
        return FXHTTPRequest(url: url, headers: headers)
    }

    private func extraParameters(span: FXRequestSpan, page: Int, key: String?) throws -> [URLQueryItem] {
        switch source {
        case .frankfurter:
            return [URLQueryItem(name: "base", value: "USD"), URLQueryItem(name: "expand", value: "providers")]
        case .currencyAPI: return [URLQueryItem(name: "base_currency", value: "USD")]
        case .exchangeRateHost: return [URLQueryItem(name: "access_key", value: key)]
        case .federalReserve: return try fedParameters(span: span)
        case .treasury: return treasuryParameters(span: span, page: page)
        default: return []
        }
    }

    private func credential() async throws -> String? {
        guard FXCapabilities.describe(source).requiresCredential else { return nil }
        let loaded: String?
        do { loaded = try await dependencies.credentials?.credential(for: source) } catch is CancellationError {
            throw CancellationError()
        } catch let error as FXError { throw error } catch {
            try Task.checkCancellation()
            throw FXError.credentialStoreUnavailable
        }
        guard let key = loaded, !key.isEmpty,
            key.count <= 512, key.utf8.allSatisfy({ (33...126).contains($0) })
        else { throw FXError.missingCredential }
        return key
    }

    private func endpoint(_ query: FXQuery, date: FinancialDate?, key: String?) throws -> String {
        let fixed: [FXSource: String] = [
            .nbg: "https://nbg.gov.ge/gw/api/ct/monetarypolicy/currencies/en/json/",
            .cbr: "https://www.cbr.ru/scripts/XML_daily.asp",
            .exchangeRateOpen: "https://open.er-api.com/v6/latest/USD",
            .federalReserve: "https://www.federalreserve.gov/datadownload/Output.aspx",
            .treasury:
                "https://api.fiscaldata.treasury.gov/services/api/fiscal_service/v1/accounting/od/rates_of_exchange",
        ]
        if let endpoint = fixed[source] { return endpoint }
        switch source {
        case .ecb:
            return "https://www.ecb.europa.eu/stats/eurofxref/"
                + (date == nil ? "eurofxref-daily.xml" : "eurofxref-hist.xml")
        case .frankfurter: return frankfurterEndpoint(query)
        case .exchangeRatePaid:
            let encoded = (key ?? "").addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""
            let root = "https://v6.exchangerate-api.com/v6/\(encoded)/"
            if let date { return root + "history/USD/\(date.year)/\(date.month)/\(date.day)" }
            return root + "latest/USD"
        case .openExchangeRates:
            return "https://openexchangerates.org/api/"
                + (date.map { "historical/\(FXDateText.string($0)).json" } ?? "latest.json")
        case .currencyAPI: return "https://api.currencyapi.com/v3/" + (date == nil ? "latest" : "historical")
        case .exchangeRateHost: return "https://api.exchangerate.host/" + (date == nil ? "live" : "historical")
        case .tbc:
            let host = options.tbcSandbox ? "test-api.tbcbank.ge" : "api.tbcbank.ge"
            return "https://\(host)/v1/exchange-rates/" + (query.variant == .tbcOfficial ? "nbg" : "commercial")
        default: throw FXError.unsupported
        }
    }

    private func frankfurterEndpoint(_ query: FXQuery) -> String {
        if case .provider(let provider) = query.variant {
            return "https://api.frankfurter.dev/v2/providers/\(provider.lowercased())/rates"
        }
        return "https://api.frankfurter.dev/v2/rates"
    }

    private var dateParameter: String {
        source == .cbr ? "date_req" : "date"
    }
    private func dateValue(_ date: FinancialDate) -> String {
        if source == .cbr { return String(format: "%02d/%02d/%04d", date.day, date.month, date.year) }
        return FXDateText.string(date)
    }
    /// A dated read asks for the ten days that end on the date, because the H.10 file has no row on days without
    /// an observation; `filtered` then keeps the latest observation at or before the date.
    private func fedParameters(span: FXRequestSpan) throws -> [URLQueryItem] {
        var values = [
            "rel": "H10", "series": "60f32914ab61dfab590e0e470153e3ae", "filetype": "csv",
            "label": "include", "layout": "seriescolumn", "type": "package",
        ]
        switch span {
        case .latest: values["lastobs"] = "10"
        case .day(let date): values["from"] = dateValue(try date.adding(days: -10)); values["to"] = dateValue(date)
        case .span(let start, let end): values["from"] = dateValue(start); values["to"] = dateValue(end)
        }
        return values.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
    }
    private func treasuryParameters(span: FXRequestSpan, page: Int) -> [URLQueryItem] {
        var items = [
            URLQueryItem(name: "sort", value: "-record_date,country_currency_desc"),
            URLQueryItem(name: "page[size]", value: "1000"),
            URLQueryItem(name: "page[number]", value: String(page)),
        ]
        switch span {
        case .latest: break
        case .day(let date):
            items.append(URLQueryItem(name: "filter", value: "record_date:lte:\(FXDateText.string(date))"))
        case .span(let start, let end):
            items.append(
                URLQueryItem(
                    name: "filter",
                    value: "record_date:gte:\(FXDateText.string(start)),record_date:lte:\(FXDateText.string(end))"))
        }
        return items
    }
}
