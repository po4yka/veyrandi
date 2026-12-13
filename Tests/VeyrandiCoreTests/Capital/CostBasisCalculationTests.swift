import Foundation
import Testing
import VeyrandiCore

struct CostBasisCalculationTests {
    @Test func disposalCannotUseFutureAcquisition() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata)
        let ref = ScopedReference(spaceID: metadata.spaceID, id: position.id)
        let lot = try CostLot(
            metadata: metadata, position: ref,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(2), quantity: ExactDecimal("3"),
                cost: Money("100", currency: .usd)))
        let inventory = try CostBasisEngine.inventory(position: ref, currency: .usd, lots: [lot])
        let trade = try Trade(
            metadata: metadata, position: ref,
            cashEvent: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            terms: TradeTerms(
                side: .sell, quantity: ExactDecimal("1"), gross: Money("50", currency: .usd),
                fees: Money("1", currency: .usd), date: CapitalCalculationFixture.date()))
        #expect(throws: DomainValidationError.self) {
            try CostBasisEngine.dispose(trade, inventory: inventory, policy: .fifo)
        }
    }
}

extension CostBasisCalculationTests {
    @Test func fifoAverageAndSpecificLotsConserveExactBasis() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata)
        let ref = ScopedReference(spaceID: metadata.spaceID, id: position.id)
        let first = try CostLot(
            metadata: metadata, position: ref,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal("10"),
                cost: Money("100", currency: .usd)))
        let second = try CostLot(
            metadata: metadata, position: ref,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(2), quantity: ExactDecimal("5"),
                cost: Money("60", currency: .usd)))
        let inventory = try CostBasisEngine.inventory(position: ref, currency: .usd, lots: [second, first])
        let trade = try Trade(
            metadata: metadata, position: ref,
            cashEvent: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            terms: TradeTerms(
                side: .sell, quantity: ExactDecimal("6"), gross: Money("84", currency: .usd),
                fees: Money("0", currency: .usd), date: CapitalCalculationFixture.date(3)))
        let fifo = try CostBasisEngine.dispose(trade, inventory: inventory, policy: .fifo)
        let average = try CostBasisEngine.dispose(trade, inventory: inventory, policy: .average)
        #expect(fifo.disposedBasis?.value == ExactRational(try ExactDecimal("60")))
        #expect(fifo.realizedGain?.value == ExactRational(try ExactDecimal("24")))
        #expect(average.disposedBasis?.value == ExactRational(try ExactDecimal("64")))
        #expect(average.realizedGain?.value == ExactRational(try ExactDecimal("20")))
        let selected = try CostBasisEngine.dispose(
            trade, inventory: inventory, policy: .selectedLots,
            selected: [
                SpecificLotQuantity(
                    lot: ScopedReference(spaceID: metadata.spaceID, id: second.id), quantity: ExactDecimal("5")),
                SpecificLotQuantity(
                    lot: ScopedReference(spaceID: metadata.spaceID, id: first.id), quantity: ExactDecimal("1")),
            ])
        #expect(selected.disposedBasis?.value == ExactRational(try ExactDecimal("70")))
        #expect(
            try selected.inventory.lots.reduce(ExactDecimal.zero) { try $0.adding($1.quantity) } == ExactDecimal("9"))
    }
    @Test func fractionalPartialDisposalAndSplitNeverRoundBasis() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata)
        let ref = ScopedReference(spaceID: metadata.spaceID, id: position.id)
        let lot = try CostLot(
            metadata: metadata, position: ref,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal("3"),
                cost: Money("100", currency: .usd)))
        let inventory = try CostBasisEngine.inventory(position: ref, currency: .usd, lots: [lot])
        let trade = try Trade(
            metadata: metadata, position: ref,
            cashEvent: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            terms: TradeTerms(
                side: .sell, quantity: ExactDecimal("1"), gross: Money("50", currency: .usd),
                fees: Money("1", currency: .usd), date: CapitalCalculationFixture.date(2)))
        let result = try CostBasisEngine.dispose(trade, inventory: inventory, policy: .fifo)
        #expect(
            result.disposedBasis?.value
                == (try ExactRational(numerator: ExactDecimal("100"), denominator: ExactDecimal("3"))))
        #expect(
            result.inventory.lots[0].cost?.value
                == (try ExactRational(numerator: ExactDecimal("200"), denominator: ExactDecimal("3"))))
        let split = try CostBasisEngine.split(result.inventory, ratio: ExactDecimal("2"))
        #expect(split.lots[0].quantity == (try ExactDecimal("4")))
        #expect(split.lots[0].cost == result.inventory.lots[0].cost)
        let unknownLot = try CostLot(
            metadata: metadata, position: ref,
            basis: LotBasis(acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal("3")))
        let unknownInventory = try CostBasisEngine.inventory(position: ref, currency: .usd, lots: [unknownLot])
        let unknown = try CostBasisEngine.dispose(trade, inventory: unknownInventory, policy: .fifo)
        #expect(unknown.disposedBasis == nil)
        #expect(unknown.realizedGain == nil)
    }
}

extension CostBasisCalculationTests {
    @Test func theSameSellTradeCannotBeDisposedTwice() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata)
        let ref = ScopedReference(spaceID: metadata.spaceID, id: position.id)
        let lot = try CostLot(
            metadata: metadata, position: ref,
            basis: LotBasis(
                acquired: CapitalCalculationFixture.date(), quantity: ExactDecimal("10"),
                cost: Money("100", currency: .usd)))
        let inventory = try CostBasisEngine.inventory(position: ref, currency: .usd, lots: [lot])
        let trade = try Trade(
            metadata: metadata, position: ref,
            cashEvent: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            terms: TradeTerms(
                side: .sell, quantity: ExactDecimal("2"), gross: Money("30", currency: .usd),
                fees: Money("0", currency: .usd), date: CapitalCalculationFixture.date(2)))
        let first = try CostBasisEngine.dispose(trade, inventory: inventory, policy: .fifo)
        #expect(first.inventory.lots[0].quantity == (try ExactDecimal("8")))
        #expect(throws: DomainValidationError.invalidValue("trade already disposed")) {
            try CostBasisEngine.dispose(trade, inventory: first.inventory, policy: .fifo)
        }
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(3))
        #expect(throws: DomainValidationError.invalidValue("trade already disposed")) {
            try CostBasisEngine.evaluate(
                CostBasisCalculationRequest(trade: trade, inventory: first.inventory, policy: .fifo),
                context: context, currentBasis: context.basis)
        }
    }
}
