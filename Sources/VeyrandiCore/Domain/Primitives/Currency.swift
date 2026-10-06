import Foundation

public struct Currency: Hashable, Sendable {
    public let code: String
    public let minorUnits: Int

    public init(code: String, minorUnits: Int) throws {
        guard code.utf8.count == 3, code.utf8.allSatisfy({ (65...90).contains($0) }),
            Self.fiatCodes.contains(code)
        else {
            throw DomainValidationError.invalidValue("currency code")
        }
        guard (0...9).contains(minorUnits) else { throw DomainValidationError.outOfRange("currency precision") }
        self.code = code
        self.minorUnits = minorUnits
    }

    // Keep historical fiat codes for dated imports. ISO metal, fund and test units are not account money.
    private static let excludedCodes: Set<String> = [
        "XAU", "XAG", "XPD", "XPT", "XBA", "XBB", "XBC", "XBD", "XDR", "XSU", "XUA", "XTS", "XXX",
        "CHE", "CHW", "CLF", "COU", "MXV", "USN", "USS", "UYI", "UYW", "ECV", "BOV",
    ]
    private static let fiatCodes = Set(Locale.Currency.isoCurrencies.map(\.identifier)).subtracting(excludedCodes)

    private init(knownCode: String, minorUnits: Int) {
        code = knownCode
        self.minorUnits = minorUnits
    }

    public static let eur = Self(knownCode: "EUR", minorUnits: 2)
    public static let usd = Self(knownCode: "USD", minorUnits: 2)
    public static let rub = Self(knownCode: "RUB", minorUnits: 2)
    public static let gel = Self(knownCode: "GEL", minorUnits: 2)
}
