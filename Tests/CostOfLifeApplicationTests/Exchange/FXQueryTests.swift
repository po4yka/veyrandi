import CostOfLifeApplication
import CostOfLifeCore
import Testing

struct FXQueryTests {
    @Test func invalidCurrency() {
        #expect(throws: (any Error).self) { try FXQuery(source: .nbg, currencies: ["BTC"]) }
    }
}
