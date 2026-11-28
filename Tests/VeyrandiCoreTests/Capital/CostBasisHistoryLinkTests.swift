import Testing
import VeyrandiCore

struct CostBasisHistoryLinkTests {
    @Test func disposalOfAnUnknownLotIsRejected() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: nil)
        let lot = try scenario.lot(quantity: "3", cost: "30")
        let sale = try scenario.trade(.sell, quantity: "1", gross: "12", day: 10)
        let disposal = try scenario.disposal(lot: lot, trade: sale.trade, quantity: "1")
        let records = CostBasisRecords(
            position: scenario.position, trades: [sale.trade], disposals: [disposal], events: [sale.event])
        #expect(throws: DomainValidationError.missingReference("history disposal links")) {
            try scenario.evaluate(records)
        }
    }

    @Test func disposalBeforeTheLotWasAcquiredIsRejected() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: nil)
        let lot = try scenario.lot(day: 15, quantity: "3", cost: "30")
        let sale = try scenario.trade(.sell, quantity: "1", gross: "12", day: 10)
        let disposal = try scenario.disposal(lot: lot, trade: sale.trade, quantity: "1")
        let records = CostBasisRecords(
            position: scenario.position, lots: [lot], trades: [sale.trade], disposals: [disposal],
            events: [sale.event])
        #expect(throws: DomainValidationError.invalidValue("history disposal lifecycle or date")) {
            try scenario.evaluate(records)
        }
    }

    @Test func acquisitionTradeMustCarryTheLotDate() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: nil)
        let lot = try scenario.lot(day: 5, quantity: "1", cost: "10")
        let buy = try scenario.trade(.buy, quantity: "1", gross: "10", day: 6)
        let base = CostBasisRecords(position: scenario.position, lots: [lot], trades: [buy.trade], events: [buy.event])
        let records = CostBasisRecords(
            base: base, actions: [],
            acquisitionTrades: [lot.id: .init(spaceID: scenario.metadata.spaceID, id: buy.trade.id)])
        #expect(throws: DomainValidationError.invalidValue("history acquisition links")) {
            try scenario.evaluate(records)
        }
    }

    @Test func lotAcquiredAfterTheOpeningNeedsItsAcquisitionTrade() throws {
        let scenario = try HistoryScenario(quantity: "3", cost: nil)
        let lot = try scenario.lot(day: 5, quantity: "1", cost: "10")
        #expect(throws: DomainValidationError.missingReference("lot acquisition trade")) {
            try scenario.evaluate(CostBasisRecords(position: scenario.position, lots: [lot]))
        }
    }
}
