import Foundation
public import VeyrandiCore

public struct NativeAveragePay: Hashable, Sendable, Decodable {
    public enum Source: String, Decodable, Sendable {
        case oecd, geostat
    }

    private enum CodingKeys: String, CodingKey {
        case amount, currency, year, source
    }

    public let money: Money
    public let year: Int
    public let source: Source

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let amount = try values.decode(Int64.self, forKey: .amount)
        guard amount > 0 else { throw DomainValidationError.invalidValue("average pay") }
        money = Money(
            ExactDecimal(integer: amount), currency: try Currency(code: values.decode(String.self, forKey: .currency)))
        year = try values.decode(Int.self, forKey: .year)
        source = try values.decode(Source.self, forKey: .source)
    }

    public func isOld(in currentYear: Int) -> Bool { year < currentYear - 3 }
}

public struct NativeAveragePayTable: Sendable, Decodable {
    public let read: FinancialDate
    public let countries: [String: NativeAveragePay]

    public static func bundled() throws -> NativeAveragePayTable {
        guard let url = Bundle.module.url(forResource: "AveragePay", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try JSONDecoder().decode(NativeAveragePayTable.self, from: Data(contentsOf: url))
    }
}
