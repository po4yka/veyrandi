import Testing
import VeyrandiCore

/// A history of 800 alternating buys and sells keeps its exact results, and its inventory holds only the open lots.
/// The `.timeLimit` trait only catches a hang: the code before the change also finishes within it. The pinned results
/// prove that the rewrite keeps them, the open-lot check guards the data shape that the cost depends on, and the growth
/// for doubled input is recorded in evidence.md and not asserted.
@Suite struct CostBasisHistoryScaleTests {
    private let tradeCount = 800

    /// Even days buy two units for `100 + day / 2` plus a fee of one. Odd days sell one and a half units for
    /// `150 + day / 2` less a fee of one. The position opens empty, so every unit comes from a buy lot, and a first-in
    /// first-out sell closes a lot every few days.
    private func records(
        _ scenario: HistoryScenario, tradeCount: Int
    ) throws -> (records: CostBasisRecords, sells: [Trade]) {
        let start = try CapitalCalculationFixture.date(1, month: 2)
        var lots: [CostLot] = []
        var trades: [Trade] = []
        var events: [LedgerEvent] = []
        var acquisitions: [EntityID<CostLot>: ScopedReference<Trade>] = [:]
        var sells: [Trade] = []
        for day in 0..<tradeCount {
            let date = try start.adding(days: day)
            let pair = day / 2
            if day.isMultiple(of: 2) {
                let buy = try scenario.trade(
                    .buy, quantity: "2", gross: String(100 + pair), fees: "1", on: date)
                let lot = try scenario.lot(on: date, quantity: "2", cost: String(101 + pair))
                acquisitions[lot.id] = ScopedReference(spaceID: scenario.metadata.spaceID, id: buy.trade.id)
                lots.append(lot)
                trades.append(buy.trade)
                events.append(buy.event)
            } else {
                let sell = try scenario.trade(
                    .sell, quantity: "1.5", gross: String(150 + pair), fees: "1", on: date)
                trades.append(sell.trade)
                events.append(sell.event)
                sells.append(sell.trade)
            }
        }
        let base = CostBasisRecords(position: scenario.position, lots: lots, trades: trades, events: events)
        return (CostBasisRecords(base: base, actions: [], acquisitionTrades: acquisitions), sells)
    }

    private struct Pin {
        let retained: String
        let disposed: String
        let gain: String
        let sellGains: [Int: String]
    }

    /// Results recorded from the evaluation before the near-linear rewrite, for the generated history.
    private static let pins: [CostBasisPolicy: Pin] = [
        .fifo: Pin(
            retained: "45050/1", disposed: "75150/1", gain: "64250/1",
            sellGains: [0: "293/4", 100: "117/1", 399: "248/1"]),
        .average: Pin(
            retained: "42020/1", disposed: "78180/1", gain: "61220/1",
            sellGains: [0: "293/4", 100: "453/4", 399: "4657/20"]),
    ]

    private func text(_ value: ExactRational) -> String {
        "\(value.canonicalNumerator)/\(value.canonicalDenominator)"
    }

    @Test(.timeLimit(.minutes(1)), arguments: [CostBasisPolicy.fifo, .average])
    func historyOfManyTradesKeepsItsExactResults(policy: CostBasisPolicy) throws {
        let scenario = try HistoryScenario(quantity: "0", cost: nil, policy: policy)
        let (records, sells) = try records(scenario, tradeCount: tradeCount)
        let result = try scenario.evaluate(records, cutoffMonth: 12, year: 2030)
        let history = try #require(result.value)
        #expect(result.gaps.isEmpty)
        #expect(history.realized.count == tradeCount / 2)
        let held = history.inventory.lots.filter { $0.quantity.isPositive }
        let heldQuantity = try held.reduce(ExactDecimal.zero) { try $0.adding($1.quantity) }
        #expect(heldQuantity == (try ExactDecimal("200")))
        let retained = try held.reduce(ExactRational.zero) { try $0.adding(#require($1.cost).value) }
        var disposed = ExactRational.zero
        var gain = ExactRational.zero
        for sell in sells {
            let value = try #require(history.realized[ScopedReference(spaceID: scenario.metadata.spaceID, id: sell.id)])
            disposed = try disposed.adding(#require(value.disposedBasis).value)
            gain = try gain.adding(#require(value.realizedGain).value)
        }
        // Every acquisition cost is either retained or disposed, whatever the lot bookkeeping.
        let acquired = try (0..<tradeCount / 2).reduce(ExactRational.zero) {
            try $0.adding(ExactRational(ExactDecimal(String(101 + $1))))
        }
        #expect(try retained.adding(disposed) == acquired)
        let pins = Self.pins[policy]
        #expect(text(retained) == pins?.retained)
        #expect(text(disposed) == pins?.disposed)
        #expect(text(gain) == pins?.gain)
        #expect(held.count == 100)
        #expect(history.inventory.lots.count == held.count)
        for (index, expected) in pins?.sellGains ?? [:] {
            let value = try #require(
                history.realized[ScopedReference(spaceID: scenario.metadata.spaceID, id: sells[index].id)])
            #expect(text(try #require(value.realizedGain).value) == expected)
        }
    }
}
