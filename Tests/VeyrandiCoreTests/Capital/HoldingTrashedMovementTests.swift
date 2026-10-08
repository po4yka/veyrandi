import Foundation
import Testing
import VeyrandiCore

struct HoldingTrashedMovementTests {
    private func trashedMetadata(_ scenario: HoldingScenario) throws -> RecordMetadata {
        try RecordMetadata.fixture(
            spaceID: scenario.metadata.spaceID, createdAt: Date(timeIntervalSince1970: 0),
            state: .trashed(removedAt: Date(timeIntervalSince1970: 10)))
    }

    private func movement(
        _ scenario: HoldingScenario, metadata: RecordMetadata, position: ScopedReference<AssetPosition>,
        date: FinancialDate
    ) throws -> AssetMovement {
        try AssetMovement(
            metadata: metadata, position: position,
            definition: AssetMovementDefinition(kind: .disposal, quantity: ExactDecimal("1"), date: date))
    }

    @Test func trashedMovementBeforeTheAnchorIsIgnored() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let stray = try movement(
            scenario, metadata: trashedMetadata(scenario), position: scenario.positionReference,
            date: CapitalCalculationFixture.date(15, month: 12, year: 2025))
        let result = try scenario.evaluate(
            AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, movements: [stray]))
        #expect(result.value?.quantity == (try HoldingExpect.decimal("5")))
    }

    @Test func trashedMovementOfAnotherPositionIsIgnored() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let other = try scenario.sibling(quantity: "5", cost: "50")
        let stray = try movement(
            scenario, metadata: trashedMetadata(scenario),
            position: ScopedReference(spaceID: scenario.metadata.spaceID, id: other.id),
            date: CapitalCalculationFixture.date(2))
        let result = try scenario.evaluate(
            AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, movements: [stray]))
        #expect(result.value?.quantity == (try HoldingExpect.decimal("5")))
    }

    @Test func effectiveMovementBeforeTheAnchorStillFails() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let early = try movement(
            scenario, metadata: scenario.metadata, position: scenario.positionReference,
            date: CapitalCalculationFixture.date(15, month: 12, year: 2025))
        #expect(throws: DomainValidationError.invalidValue("holding movement owner or date")) {
            try scenario.evaluate(
                AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, movements: [early]))
        }
    }

    @Test func effectiveMovementOfAnotherPositionStillFails() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let other = try scenario.sibling(quantity: "5", cost: "50")
        let stray = try movement(
            scenario, metadata: scenario.metadata,
            position: ScopedReference(spaceID: scenario.metadata.spaceID, id: other.id),
            date: CapitalCalculationFixture.date(2))
        #expect(throws: DomainValidationError.invalidValue("holding movement owner or date")) {
            try scenario.evaluate(
                AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, movements: [stray]))
        }
    }
}
