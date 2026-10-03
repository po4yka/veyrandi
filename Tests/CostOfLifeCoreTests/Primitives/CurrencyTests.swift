import CostOfLifeCore
import Testing

struct CurrencyTests {
    @Test("Ledger denominations accept fiat currencies and reject crypto or unknown codes")
    func fiatDenominations() throws {
        #expect(throws: DomainValidationError.self) { try Currency(code: "BTC", minorUnits: 8) }
        #expect(throws: DomainValidationError.self) { try Currency(code: "ZZZ", minorUnits: 2) }
        #expect(try Currency(code: "JPY", minorUnits: 0).code == "JPY")
        #expect(try Currency(code: "DEM", minorUnits: 2).code == "DEM")
        #expect(throws: DomainValidationError.self) { try Currency(code: "XAU", minorUnits: 2) }
    }
}
