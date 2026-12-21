public import Foundation
public import VeyrandiCore

public enum NativeStatisticalSource: String, CaseIterable, Hashable, Sendable {
    case geostat, eurostat, worldBank

    public var publisher: String {
        switch self {
        case .geostat: "National Statistics Office of Georgia"
        case .eurostat: "Eurostat"
        case .worldBank: "World Bank"
        }
    }

    public var host: String {
        switch self {
        case .geostat: "pc-axis.geostat.ge"
        case .eurostat: "ec.europa.eu"
        case .worldBank: "api.worldbank.org"
        }
    }

    public var series: String {
        switch self {
        case .geostat: "income.px"
        case .eurostat: "ilc_di01"
        case .worldBank: "pip"
        }
    }

    public var geographies: [String] {
        switch self {
        case .geostat: ["GE"]
        case .eurostat: ["EU27_2020"] + Self.euMembers
        case .worldBank: ["RU"]
        }
    }

    public var currency: Currency {
        switch self {
        case .geostat: .gel
        case .eurostat: .eur
        case .worldBank: .rub
        }
    }

    public var attributionURL: URL? {
        switch self {
        case .geostat: URL(string: "https://www.geostat.ge/en/modules/categories/50/household-incomes")
        case .eurostat: URL(string: "https://ec.europa.eu/eurostat/databrowser/view/ilc_di01/default/table")
        case .worldBank: URL(string: "https://pip.worldbank.org/country-profiles/RUS")
        }
    }

    static let euMembers = [
        "AT", "BE", "BG", "CY", "CZ", "DE", "DK", "EE", "EL", "ES", "FI", "FR", "HR", "HU", "IE", "IT", "LT", "LU",
        "LV", "MT", "NL", "PL", "PT", "RO", "SE", "SI", "SK",
    ]
}

public struct NativeStatisticalTable: Hashable, Sendable {
    public enum Values: Hashable, Sendable {
        case deciles([ExactDecimal])
        case monthlyAverage(ExactDecimal)
    }

    public let source: NativeStatisticalSource
    public let geography: String
    public let year: Int
    public let values: Values
    public let release: String
    public let retrievedAt: Date

    public init(
        source: NativeStatisticalSource, geography: String, year: Int, values: Values, release: String,
        retrievedAt: Date
    ) throws {
        guard source.geographies.contains(geography), (1990...2100).contains(year), !release.isEmpty else {
            throw DomainValidationError.invalidValue("statistical table")
        }
        switch values {
        case .deciles(let cuts):
            guard source == .eurostat, cuts.count == 9, cuts.allSatisfy({ $0 > .zero }),
                zip(cuts, cuts.dropFirst()).allSatisfy({ $0 < $1 })
            else { throw DomainValidationError.invalidValue("decile cut-offs") }
        case .monthlyAverage(let value):
            guard source != .eurostat, value > .zero else {
                throw DomainValidationError.invalidValue("monthly average")
            }
        }
        self.source = source; self.geography = geography; self.year = year; self.values = values
        self.release = release; self.retrievedAt = retrievedAt
    }
}

public protocol NativeStatisticalSourceReader: Sendable {
    func latest(_ source: NativeStatisticalSource, geography: String) async throws -> NativeStatisticalTable
}
