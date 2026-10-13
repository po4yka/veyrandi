public struct Currency: Hashable, Sendable {
    /// The pinned accepted codes, independent of device language or region.
    public static var supportedCodes: [String] { CurrencyCatalog.supportedCodes }
    public let code: String
    public let minorUnits: Int

    /// Creates a catalog currency. Its precision comes from the pinned catalog.
    public init(code: String) throws {
        guard code.utf8.count == 3, code.utf8.allSatisfy({ (65...90).contains($0) }),
            let minorUnits = CurrencyCatalog.minorUnits(for: code)
        else {
            throw DomainValidationError.invalidValue("currency code")
        }
        self.code = code
        self.minorUnits = minorUnits
    }

    /// Checks a code and precision pair, for example a decoded one, against the catalog.
    public init(code: String, minorUnits: Int) throws {
        try self.init(code: code)
        guard minorUnits == self.minorUnits else { throw DomainValidationError.invalidValue("currency precision") }
    }

    private init(knownCode: String, minorUnits: Int) {
        code = knownCode
        self.minorUnits = minorUnits
    }

    public static let eur = Self(knownCode: "EUR", minorUnits: 2)
    public static let usd = Self(knownCode: "USD", minorUnits: 2)
    public static let rub = Self(knownCode: "RUB", minorUnits: 2)
    public static let gel = Self(knownCode: "GEL", minorUnits: 2)
}
