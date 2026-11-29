public struct Currency: Hashable, Sendable {
    public static var supportedCodes: [String] { CurrencyCatalog.supportedCodes }
    public let code: String
    public let minorUnits: Int

    public init?(isoCode code: String) {
        guard code.utf8.count == 3, code.utf8.allSatisfy({ (65...90).contains($0) }),
            let minorUnits = CurrencyCatalog.minorUnits(for: code)
        else { return nil }
        self.code = code
        self.minorUnits = minorUnits
    }

    public init(code: String) throws {
        guard let currency = Self(isoCode: code) else { throw DomainValidationError.invalidValue("currency code") }
        self = currency
    }

    public init(code: String, minorUnits: Int) throws {
        try self.init(code: code)
        guard minorUnits == self.minorUnits else { throw DomainValidationError.invalidValue("currency precision") }
    }

    public init?(supportedCode code: String) {
        guard let minorUnits = CurrencyCatalog.minorUnits(for: code) else { return nil }
        self.init(knownCode: code, minorUnits: minorUnits)
    }

    private init(knownCode: String, minorUnits: Int) {
        code = knownCode
        self.minorUnits = minorUnits
    }

    public static var supported: [Currency] { supportedCodes.compactMap(Currency.init(supportedCode:)) }

    public var quantization: DecimalQuantization { DecimalQuantization(catalogScale: minorUnits) }

    public static let eur = Self(knownCode: "EUR", minorUnits: 2)
    public static let usd = Self(knownCode: "USD", minorUnits: 2)
    public static let rub = Self(knownCode: "RUB", minorUnits: 2)
    public static let gel = Self(knownCode: "GEL", minorUnits: 2)
}
