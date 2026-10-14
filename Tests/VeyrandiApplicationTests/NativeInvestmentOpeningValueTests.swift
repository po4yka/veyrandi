import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeInvestmentOpeningValueTests {
    @Test(arguments: ["0.5", "0." + String(repeating: "0", count: 127) + "1"])
    func originalEditValuesPreserveExactOwnershipQuantityAndSubCentCost(ownership: String) throws {
        let fixture = try NativeEntryFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let cost = try Money("0.0001", currency: .eur)
        let position = try AssetPosition(
            metadata: metadata, asset: .init(spaceID: fixture.space, id: .init()),
            basis: .init(quantity: .init("12.25"), ownership: .init(ownership), cost: cost, asOf: fixture.day))
        let lot = try CostLot(
            metadata: metadata, position: .init(spaceID: fixture.space, id: position.id),
            basis: .init(acquired: fixture.day, quantity: .init("12.25"), cost: cost))
        let source = try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))
        let values = try NativeInvestmentOpeningPreparation.originalValues(source)
        #expect(values.quantity == position.basis.quantity)
        #expect(values.cost == cost)
        let reproduced = try NativeInvestmentOpening(
            quantity: values.quantity, ownershipPercent: values.ownershipPercent, cost: values.cost)
        #expect(reproduced.ownership == position.basis.ownership)
        #expect(reproduced.cost == position.basis.cost)
        #expect(reproduced.quantity == position.basis.quantity)
    }
}
