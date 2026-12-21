public import Foundation
public import VeyrandiApplication
import VeyrandiCore

public enum NativeStatisticsError: Error, Equatable, Sendable {
    case noChannel, unavailable, invalidResponse
}

public struct NativeStatisticsOffices: NativeStatisticalSourceReader {
    public static let maximumBytes = 64_000
    private let transport: any SecureHTTPTransport
    private let now: @Sendable () -> Date

    public init(transport: any SecureHTTPTransport, now: @escaping @Sendable () -> Date) {
        self.transport = transport; self.now = now
    }

    public static func live(now: @escaping @Sendable () -> Date) throws -> NativeStatisticsOffices {
        .init(
            transport: SecureURLSessionTransport(
                limits: try SecureTransportLimits(maximumBytes: maximumBytes, timeout: 25)), now: now)
    }

    public func latest(
        _ source: NativeStatisticalSource, geography: String
    ) async throws -> NativeStatisticalTable {
        guard source.geographies.contains(geography) else { throw NativeStatisticsError.noChannel }
        let request = try Self.request(source, geography: geography)
        let response: SecureHTTPResponse
        do {
            response = try await transport.send(request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw NativeStatisticsError.unavailable
        }
        guard response.status == 200 else { throw NativeStatisticsError.unavailable }
        do {
            switch source {
            case .eurostat: return try Self.eurostat(response.data, geography: geography, at: now())
            case .geostat: return try Self.geostat(response.data, at: now())
            case .worldBank: return try Self.worldBank(response.data, at: now())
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
            guard
                let url = URL(
                    string: "https://pc-axis.geostat.ge/PXWeb/api/v1/en/Database/Social%20Statistics/"
                        + "Living%20Conditions%2C%20Subsistence%20Minimum/income.px/")
            else { throw NativeStatisticsError.noChannel }
            let query =
                #"{"query":[{"code":"Target","selection":{"filter":"item","values":["2"]}},"#
                + #"{"code":"Source","selection":{"filter":"item","values":["0"]}},"#
                + #"{"code":"Area","selection":{"filter":"item","values":["2"]}}],"#
                + #""response":{"format":"json-stat"}}"#
            let body = Data(query.utf8)
            return SecureHTTPRequest(
                method: .post, url: url, headers: ["Content-Type": "application/json", "Accept": "application/json"],
                body: body)
        case .worldBank:
            guard
                let url = URL(
                    string: "https://api.worldbank.org/pip/v1/pip?country=RUS&year=MRV"
                        + "&reporting_level=national&format=json")
            else { throw NativeStatisticsError.noChannel }
            return SecureHTTPRequest(url: url, headers: ["Accept": "application/json"])
        }
    }

    static func eurostat(_ data: Data, geography: String, at instant: Date) throws -> NativeStatisticalTable {
        let set = try JSONDecoder().decode(JSONStat<JSONStatNumber>.self, from: data)
        guard let quantiles = set.dimension["quant_inc"]?.category.index,
            let geo = set.dimension["geo"]?.category.index, geo.keys.sorted() == [geography],
            let time = set.dimension["time"]?.category.index, time.count == 1, let label = time.keys.first,
            let year = Int(label), set.checkedCellCount == 9,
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

    static func cells(_ sizes: [Int]) -> Int? {
        var total = 1
        for size in sizes {
            let (product, overflow) = total.multipliedReportingOverflow(by: size)
            guard size > 0, !overflow else { return nil }
            total = product
        }
        return total
    }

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

    static func worldBank(_ data: Data, at instant: Date) throws -> NativeStatisticalTable {
        let rows = try JSONDecoder().decode([WorldBankSurvey].self, from: data).filter {
            $0.country == "RUS" && $0.level == "national" && $0.welfare == "income" && !$0.interpolated
        }
        guard let row = rows.max(by: { $0.year < $1.year }) else { throw NativeStatisticsError.invalidResponse }
        let daily = try ExactRational(ExactDecimal(row.mean.text))
            .multiplied(by: ExactRational(ExactDecimal(row.ppp.text)))
            .multiplied(by: ExactRational(ExactDecimal(row.cpi.text)))
        let monthly = try daily.multiplied(by: ExactRational(ExactDecimal(integer: 365)))
            .divided(by: ExactRational(ExactDecimal(integer: 12)))
        let average = try monthly.quantized(using: DecimalQuantization(scale: 2)).value
        return try NativeStatisticalTable(
            source: .worldBank, geography: "RU", year: row.year, values: .monthlyAverage(average),
            release: "\(row.year)|\(average.canonicalString)", retrievedAt: instant)
    }
}

struct WorldBankSurvey: Decodable {
    let country: String
    let level: String
    let welfare: String
    let year: Int
    let mean: JSONStatNumber
    let ppp: JSONStatNumber
    let cpi: JSONStatNumber
    let interpolated: Bool

    enum CodingKeys: String, CodingKey {
        case country = "country_code"
        case level = "reporting_level"
        case welfare = "welfare_type"
        case year = "reporting_year"
        case mean, ppp, cpi
        case interpolated = "is_interpolated"
    }
}

struct JSONStatNumber: Decodable {
    let text: String
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let value = try container.decode(Decimal.self)
        text = NSDecimalNumber(decimal: value).stringValue
    }
}

struct JSONStatCategory: Decodable { let index: [String: Int] }

struct JSONStat<Value: Decodable>: Decodable {
    struct Dimension: Decodable {
        let category: JSONStatCategory
    }

    let id: [String]
    let size: [Int]
    let updated: String?
    let value: [String: Value]
    let dimension: [String: Dimension]

    var checkedCellCount: Int? {
        guard id.count == size.count, Set(id).count == id.count, Set(id) == Set(dimension.keys),
            let total = NativeStatisticsOffices.cells(size)
        else { return nil }
        for (name, count) in zip(id, size) {
            guard let index = dimension[name]?.category.index, index.count == count,
                Set(index.values).count == count, index.values.allSatisfy({ (0..<count).contains($0) })
            else { return nil }
        }
        guard
            value.keys.allSatisfy({ key in
                guard let offset = Int(key) else { return false }
                return (0..<total).contains(offset) && String(offset) == key
            })
        else { return nil }
        return total
    }

    func value(at labels: [String: String]) -> Value? {
        var offset = 0
        for (name, count) in zip(id, size) {
            guard let label = labels[name], let position = dimension[name]?.category.index[label],
                count > 0, (0..<count).contains(position)
            else { return nil }
            let (product, overflow) = offset.multipliedReportingOverflow(by: count)
            let (next, sumOverflow) = product.addingReportingOverflow(position)
            guard !overflow, !sumOverflow else { return nil }
            offset = next
        }
        return value[String(offset)]
    }
}

struct GeostatCategory: Decodable {
    let index: [String: Int]
    let label: [String: String]
}

struct GeostatDimension: Decodable {
    let category: GeostatCategory
}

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

struct GeostatDataset: Decodable {
    let dimension: GeostatDimensions
    let value: [JSONStatNumber?]
}

struct GeostatResponse: Decodable {
    let dataset: GeostatDataset
}
