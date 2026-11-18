public import Foundation
public import VeyrandiApplication
import VeyrandiCore

/// Why a statistics read failed. No case carries a URL, a header, or a body.
public enum NativeStatisticsError: Error, Equatable, Sendable {
    case noChannel, unavailable, invalidResponse
}

/// The statistics offices of Settings › Privacy (owner decision 2026-11-11): one keyless request to the office that
/// the person turned on, over the ephemeral HTTPS transport, with no retry. The request names the series and the
/// area only. Each response is at most 64 KB; a larger one fails.
public struct NativeStatisticsOffices: NativeStatisticalSourceReader {
    /// The response limit of each source. The observed responses were about 3.5 KB (Eurostat) and 1.2 KB (Geostat).
    public static let maximumBytes = 64_000
    private let transport: any SecureHTTPTransport
    private let now: @Sendable () -> Date

    public init(transport: any SecureHTTPTransport, now: @escaping @Sendable () -> Date = Date.init) {
        self.transport = transport; self.now = now
    }

    public static func live() throws -> NativeStatisticsOffices {
        .init(
            transport: SecureURLSessionTransport(
                limits: try SecureTransportLimits(maximumBytes: maximumBytes, timeout: 25)))
    }

    public func latest(
        _ source: NativeStatisticalSource, geography: String
    ) async throws -> NativeStatisticalTable {
        guard source.hasChannel, source.geographies.contains(geography) else { throw NativeStatisticsError.noChannel }
        let request = try Self.request(source, geography: geography)
        let response: SecureHTTPResponse
        do { response = try await transport.send(request) } catch { throw NativeStatisticsError.unavailable }
        guard response.status == 200 else { throw NativeStatisticsError.unavailable }
        do {
            switch source {
            case .eurostat: return try Self.eurostat(response.data, geography: geography, at: now())
            case .geostat: return try Self.geostat(response.data, at: now())
            case .rosstat: throw NativeStatisticsError.noChannel
            }
        } catch let error as NativeStatisticsError {
            throw error
        } catch {
            throw NativeStatisticsError.invalidResponse
        }
    }

    static func request(_ source: NativeStatisticalSource, geography: String) throws -> SecureHTTPRequest {
        switch source {
        case .eurostat:
            var components = URLComponents(
                string: "https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/ilc_di01")
            components?.queryItems =
                [
                    .init(name: "format", value: "JSON"), .init(name: "lang", value: "EN"),
                    .init(name: "geo", value: geography), .init(name: "statinfo", value: "TC"),
                    .init(name: "unit", value: "EUR"),
                ] + (1...9).map { URLQueryItem(name: "quant_inc", value: "D\($0)") }
                + [.init(name: "lastTimePeriod", value: "1")]
            guard let url = components?.url else { throw NativeStatisticsError.noChannel }
            return SecureHTTPRequest(url: url, headers: ["Accept": "application/json"])
        case .geostat:
            // The table path needs the trailing slash; without it the server answers 404.
            guard
                let url = URL(
                    string: "https://pc-axis.geostat.ge/PXWeb/api/v1/en/Database/Social%20Statistics/"
                        + "Living%20Conditions%2C%20Subsistence%20Minimum/income.px/")
            else { throw NativeStatisticsError.noChannel }
            // Per capita, total income, Georgia as a whole; every year, the latest is chosen locally.
            let query =
                #"{"query":[{"code":"Target","selection":{"filter":"item","values":["2"]}},"#
                + #"{"code":"Source","selection":{"filter":"item","values":["0"]}},"#
                + #"{"code":"Area","selection":{"filter":"item","values":["2"]}}],"#
                + #""response":{"format":"json-stat"}}"#
            let body = Data(query.utf8)
            return SecureHTTPRequest(
                method: .post, url: url, headers: ["Content-Type": "application/json", "Accept": "application/json"],
                body: body)
        case .rosstat:
            throw NativeStatisticsError.noChannel
        }
    }

    /// JSON-stat 2.0 of `ilc_di01` with one area, one year, and the nine top cut-offs D1 to D9.
    static func eurostat(_ data: Data, geography: String, at instant: Date) throws -> NativeStatisticalTable {
        let set = try JSONDecoder().decode(JSONStat.self, from: data)
        guard let quantiles = set.dimension["quant_inc"]?.category.index,
            let geo = set.dimension["geo"]?.category.index, geo.keys.sorted() == [geography],
            let time = set.dimension["time"]?.category.index, time.count == 1, let label = time.keys.first,
            let year = Int(label), set.id.count == set.size.count, cells(set.size) == 9,
            let updated = set.updated
        else { throw NativeStatisticsError.invalidResponse }
        let cuts = try (1...9).map { decile -> ExactDecimal in
            guard let position = quantiles["D\(decile)"], let value = set.value[String(position)] else {
                throw NativeStatisticsError.invalidResponse
            }
            return try ExactDecimal(value.text)
        }
        return try NativeStatisticalTable(
            source: .eurostat, geography: geography, year: year, values: .deciles(cuts), release: updated,
            retrievedAt: instant)
    }

    /// The cell count of the dimension sizes of a response, or nil for a size below one or a count too large for `Int`.
    static func cells(_ sizes: [Int]) -> Int? {
        var total = 1
        for size in sizes {
            let (product, overflow) = total.multipliedReportingOverflow(by: size)
            guard size > 0, !overflow else { return nil }
            total = product
        }
        return total
    }

    /// JSON-stat 1.0 of `income.px` with one value for each year; the latest year with a value wins. The table gives
    /// no useful update stamp, so the release is the year and the value.
    static func geostat(_ data: Data, at instant: Date) throws -> NativeStatisticalTable {
        let body = data.starts(with: [0xEF, 0xBB, 0xBF]) ? data.dropFirst(3) : data[...]
        let set = try JSONDecoder().decode(GeostatResponse.self, from: Data(body)).dataset
        guard let years = set.dimension.years?.category, cells(set.dimension.size) == set.value.count else {
            throw NativeStatisticsError.invalidResponse
        }
        let ordered = years.index.sorted { $0.value < $1.value }
        guard
            let latest = ordered.last(where: { set.value.indices.contains($0.value) && set.value[$0.value] != nil }),
            let label = years.label[latest.key], let year = Int(label), let value = set.value[latest.value]
        else { throw NativeStatisticsError.invalidResponse }
        let average = try ExactDecimal(value.text)
        return try NativeStatisticalTable(
            source: .geostat, geography: "GE", year: year, values: .monthlyAverage(average),
            release: "\(year)|\(average.canonicalString)", retrievedAt: instant)
    }
}

/// A JSON number kept as its exact text, so no binary float rounds it.
struct JSONStatNumber: Decodable {
    let text: String
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let value = try container.decode(Decimal.self)
        text = NSDecimalNumber(decimal: value).stringValue
    }
}

/// The category index of one JSON-stat dimension.
struct JSONStatCategory: Decodable { let index: [String: Int] }

/// The parts of a JSON-stat 2.0 dataset that the Eurostat reader needs.
struct JSONStat: Decodable {
    struct Dimension: Decodable {
        let category: JSONStatCategory
    }

    let id: [String]
    let size: [Int]
    let updated: String?
    let value: [String: JSONStatNumber]
    let dimension: [String: Dimension]
}

/// The category of one Geostat dimension.
struct GeostatCategory: Decodable {
    let index: [String: Int]
    let label: [String: String]
}

/// One dimension of a Geostat dataset.
struct GeostatDimension: Decodable {
    let category: GeostatCategory
}

/// The dimensions of a Geostat dataset: the size and the years.
struct GeostatDimensions: Decodable {
    let size: [Int]
    let years: GeostatDimension?

    private struct Key: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: Key.self)
        size = try container.decode([Int].self, forKey: Key(stringValue: "size"))
        years = try container.decodeIfPresent(GeostatDimension.self, forKey: Key(stringValue: "Year"))
    }
}

/// The dataset of a PX-Web JSON-stat 1.0 response.
struct GeostatDataset: Decodable {
    let dimension: GeostatDimensions
    let value: [JSONStatNumber?]
}

/// The parts of a PX-Web JSON-stat 1.0 response that the Geostat reader needs.
struct GeostatResponse: Decodable {
    let dataset: GeostatDataset
}
