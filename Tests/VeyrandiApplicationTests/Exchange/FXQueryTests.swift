import Testing
import VeyrandiApplication
import VeyrandiCore

struct FXQueryTests {
    @Test func invalidCurrency() {
        #expect(throws: (any Error).self) { try FXQuery(source: .nbg, currencies: ["BTC"]) }
    }
}
