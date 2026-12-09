import Foundation
import Testing
import VeyrandiCore

struct CapturedAccountMovementTests {
    private struct CashFixture {
        let metadata: RecordMetadata
        let unit: AccountUnit
        let component: EventComponent
        let eventID = EntityID<LedgerEvent>()
        let firstID = EntityID<AccountMovement>()
        let secondID = EntityID<AccountMovement>()

        init(_ metadata: RecordMetadata) throws {
            self.metadata = metadata
            unit = try CapitalCalculationFixture.brokerUnit(metadata).unit
            component = try EventComponent(
                metadata: metadata, purpose: .assetPrincipal, amount: Money("10", currency: .usd))
        }

        func event(first: String, second: String, revision: UInt64 = 0) throws -> LedgerEvent {
            let reference = ScopedReference(spaceID: metadata.spaceID, id: component.id)
            func movement(_ id: EntityID<AccountMovement>, _ amount: String, _ rev: UInt64) throws -> AccountMovement {
                let record = try RecordMetadata(
                    spaceID: metadata.spaceID, revision: Revision(rev), createdAt: Date(timeIntervalSince1970: 0))
                return try AccountMovement(
                    id: id, metadata: record, component: reference, unit: unit,
                    amount: Money(amount, currency: .usd))
            }
            return try LedgerEvent(
                id: eventID, metadata: metadata,
                dates: DateRoles(
                    financialDate: CapitalCalculationFixture.date(2), recordedAt: Date(timeIntervalSince1970: 0)),
                content: LedgerEventContent(
                    components: [component],
                    movements: [try movement(firstID, first, revision), try movement(secondID, second, 0)]))
        }
    }

    private func inputs(
        _ scenario: HoldingScenario, event: LedgerEvent, movementID: EntityID<AssetMovement>
    ) throws -> [CalculationInputRevision] {
        let acquisition = try AssetMovement(
            id: movementID, metadata: scenario.metadata, position: scenario.positionReference,
            definition: AssetMovementDefinition(
                kind: .acquisition, quantity: ExactDecimal("1"), date: CapitalCalculationFixture.date(2),
                cashEvent: ScopedReference(spaceID: scenario.metadata.spaceID, id: event.id)))
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [acquisition], events: [event])
        return try scenario.evaluate(input).context.inputs
    }

    @Test func movementRevisionAndAmountChangeTheCapturedInputs() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let cash = try CashFixture(scenario.metadata)
        let id = EntityID<AssetMovement>()
        let base = try inputs(scenario, event: cash.event(first: "-4", second: "-6"), movementID: id)
        #expect(base == (try inputs(scenario, event: cash.event(first: "-4", second: "-6"), movementID: id)))
        #expect(base != (try inputs(scenario, event: cash.event(first: "-3", second: "-7"), movementID: id)))
        #expect(
            base != (try inputs(scenario, event: cash.event(first: "-4", second: "-6", revision: 1), movementID: id)))
    }
}
