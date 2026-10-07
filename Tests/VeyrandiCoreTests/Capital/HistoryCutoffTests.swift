import Testing
import VeyrandiCore

struct HistoryCutoffTests {
    @Test func cutoffBeforeTheAnchorIsOutOfRange() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: "100")
        let lot = try scenario.lot(quantity: "3", cost: "100")
        let records = CostBasisRecords(position: scenario.position, lots: [lot])
        #expect(throws: DomainValidationError.outOfRange("history opening date")) {
            try scenario.evaluate(records, cutoffDay: 31, cutoffMonth: 12, year: 2025)
        }
    }
}
