public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public struct NativeEurostatMortality: Sendable {
    public static let maximumBytes = 2_000_000
    private let transport: any SecureHTTPTransport

    public init(transport: any SecureHTTPTransport) {
        self.transport = transport
    }

    public static func live() throws -> NativeEurostatMortality {
        .init(
            transport: SecureURLSessionTransport(
                limits: try SecureTransportLimits(maximumBytes: maximumBytes, timeout: 30)))
    }

    @concurrent
    public func latest(on day: FinancialDate) async throws -> NativeEurostatRelease {
        let data = try await response()
        try Task.checkCancellation()
        return try Self.release(data: data, retrieved: day)
    }

    func response() async throws -> Data {
        guard let url = Self.request else { throw NativeStatisticsError.noChannel }
        let response: SecureHTTPResponse
        do {
            response = try await transport.send(SecureHTTPRequest(url: url, headers: ["Accept": "application/json"]))
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw NativeStatisticsError.unavailable
        }
        guard response.status == 200 else { throw NativeStatisticsError.unavailable }
        return response.data
    }
}

extension NativeEurostatMortality {
    public static let countries = [
        "AT", "BE", "BG", "CY", "CZ", "DE", "DK", "EE", "EL", "ES", "FI", "FR", "HR", "HU", "IE", "IT", "LT", "LU",
        "LV", "MT", "NL", "PL", "PT", "RO", "SE", "SI", "SK", "IS", "LI", "NO", "CH", "AL", "BA", "GE", "MD", "ME",
        "MK", "RS", "TR", "UA",
    ]
    private static let sexes = ["F", "M", "T"]
    private static let openAge = 95

    public static var request: URL? {
        var components = URLComponents(
            string: "https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/demo_mlifetable")
        components?.queryItems =
            [
                .init(name: "format", value: "JSON"), .init(name: "lang", value: "EN"),
                .init(name: "lastTimePeriod", value: "1"),
            ] + sexes.map { URLQueryItem(name: "sex", value: $0) }
            + ["PROBDEATH", "DEATHRATE", "LIFEXP"].map { URLQueryItem(name: "indic_de", value: $0) }
            + countries.map { URLQueryItem(name: "geo", value: $0) }
        return components?.url
    }

    public static func release(data: Data, retrieved: FinancialDate?) throws -> NativeEurostatRelease {
        let set = try JSONDecoder().decode(JSONStat<Double>.self, from: data)
        guard set.checkedCellCount != nil, Set(set.id) == ["freq", "indic_de", "sex", "age", "geo", "time"],
            let times = set.dimension["time"]?.category.index, times.count == 1, let time = times.keys.first,
            let year = Int(time), let updated = set.updated, updated.count >= 10,
            let geos = set.dimension["geo"]?.category.index, let ages = set.dimension["age"]?.category.index
        else { throw DomainValidationError.invalidValue("Eurostat life table response with one year required") }
        let labels = ["Y_LT1"] + (1..<openAge).map { "Y\($0)" }
        guard labels.allSatisfy({ ages[$0] != nil }) else { throw NativeStatisticsError.invalidResponse }
        func value(_ indicator: String, _ sex: String, _ age: String, _ geo: String) -> Double? {
            set.value(at: ["freq": "A", "indic_de": indicator, "sex": sex, "age": age, "geo": geo, "time": time])
        }
        var series: [NativeEurostatRelease.Series] = []
        for geo in geos.keys.sorted() where countries.contains(geo) {
            for code in sexes {
                let probabilities = labels.compactMap { value("PROBDEATH", code, $0, geo) }
                guard probabilities.count == labels.count,
                    let rate = value("DEATHRATE", code, "Y_GE\(openAge)", geo),
                    let published = value("LIFEXP", code, "Y_LT1", geo)
                else { continue }
                series.append(
                    .init(
                        country: geo == "EL" ? "GR" : geo,
                        choice: code == "F" ? .female : code == "M" ? .male : .combined,
                        probabilities: probabilities, rate: rate, expectation: published))
            }
        }
        return try NativeEurostatRelease(
            year: year, updated: updated, series: series, response: data, retrieved: retrieved)
    }
}
