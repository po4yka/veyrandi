import Testing
import VeyrandiApplication
import VeyrandiCore

struct FXQueryTests {
    @Test func invalidCurrency() {
        #expect(throws: (any Error).self) { try FXQuery(source: .nbg, currencies: ["BTC"]) }
    }
}

extension FXQueryTests {
    @Test func providerNameCaseDoesNotChangeIdentity() throws {
        let lower = try FXQuery(source: .frankfurter, variant: .provider("ecb"))
        let upper = try FXQuery(source: .frankfurter, variant: .provider("ECB"))
        #expect(lower.variant == .provider("ECB"))
        #expect(lower == upper)
        #expect(lower.cacheKey == upper.cacheKey)
    }

    @Test func providerNameStillRejectsDigitsAndSpaces() {
        #expect(throws: FXError.invalidRequest) { try FXQuery(source: .frankfurter, variant: .provider("ECB1")) }
        #expect(throws: FXError.invalidRequest) { try FXQuery(source: .frankfurter, variant: .provider("E CB")) }
    }
}
