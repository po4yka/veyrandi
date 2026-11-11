public import Foundation
public import VeyrandiCore

/// An official statistics office that the person can turn on (owner decision 2026-11-11). Each source is off until
/// the person accepts its disclosure, and each one turns on and off by itself. A request names a country and a
/// series only: no income, record, or other private value. Each source needs a rights check before release.
public enum NativeStatisticalSource: String, CaseIterable, Hashable, Sendable {
    case geostat, eurostat, rosstat

    /// The office, as the attribution names it.
    public var publisher: String {
        switch self {
        case .geostat: "National Statistics Office of Georgia"
        case .eurostat: "Eurostat"
        case .rosstat: "Federal State Statistics Service"
        }
    }

    /// The host that receives the request, for the disclosure.
    public var host: String {
        switch self {
        case .geostat: "pc-axis.geostat.ge"
        case .eurostat: "ec.europa.eu"
        case .rosstat: "rosstat.gov.ru"
        }
    }

    /// The series of the source. Each one has a fixed contract; see `NativeStatisticalTable.Values`.
    public var series: String {
        switch self {
        case .geostat: "income.px"
        case .eurostat: "ilc_di01"
        case .rosstat: ""
        }
    }

    /// False while the source has no channel that the app can read. Such a source cannot be turned on.
    public var hasChannel: Bool { self != .rosstat }

    /// The areas that the person can choose. Eurostat covers the EU and each member state.
    public var geographies: [String] {
        switch self {
        case .geostat: ["GE"]
        case .eurostat: ["EU27_2020"] + Self.euMembers
        case .rosstat: ["RU"]
        }
    }

    /// The currency of the values of the source.
    public var currency: Currency {
        switch self {
        case .geostat: .gel
        case .eurostat: .eur
        case .rosstat: .rub
        }
    }

    /// The page that the attribution links to.
    public var attributionURL: URL? {
        switch self {
        case .geostat: URL(string: "https://www.geostat.ge/en/modules/categories/50/household-incomes")
        case .eurostat: URL(string: "https://ec.europa.eu/eurostat/databrowser/view/ilc_di01/default/table")
        case .rosstat: nil
        }
    }

    static let euMembers = [
        "AT", "BE", "BG", "CY", "CZ", "DE", "DK", "EE", "EL", "ES", "FI", "FR", "HR", "HU", "IE", "IT", "LT", "LU",
        "LV", "MT", "NL", "PL", "PT", "RO", "SE", "SI", "SK",
    ]
}

/// The latest published table of one series. Values stay exact as the source gives them.
public struct NativeStatisticalTable: Hashable, Sendable {
    public enum Values: Hashable, Sendable {
        /// Eurostat `ilc_di01`: the top cut-off of deciles 1 to 9 of the annual equivalised net income of persons.
        case deciles([ExactDecimal])
        /// Geostat `income.px`: the average monthly total income per person, cash and non-cash.
        case monthlyAverage(ExactDecimal)
    }

    public let source: NativeStatisticalSource
    public let geography: String
    public let year: Int
    public let values: Values
    /// The identity of the release: the source's update stamp, or the year and values when it gives none.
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
            guard source == .geostat, value > .zero else {
                throw DomainValidationError.invalidValue("monthly average")
            }
        }
        self.source = source; self.geography = geography; self.year = year; self.values = values
        self.release = release; self.retrievedAt = retrievedAt
    }
}

/// Reads the latest table of a source for one area. A request carries no private value.
public protocol NativeStatisticalSourceReader: Sendable {
    func latest(_ source: NativeStatisticalSource, geography: String) async throws -> NativeStatisticalTable
}
