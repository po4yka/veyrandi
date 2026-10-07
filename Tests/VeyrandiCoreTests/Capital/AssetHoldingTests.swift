import Foundation
import Testing
import VeyrandiCore

/// One position with synthetic movements and actions, evaluated through `AssetPositionRun`.
struct HoldingScenario {
    let metadata: RecordMetadata
    let asset: ScopedReference<Asset>
    let position: AssetPosition

    init(
        quantity: String, cost: String? = nil, ownership: String = "1", policy: CostBasisPolicy = .fifo
    ) throws {
        metadata = try RecordMetadata(spaceID: SpaceID())
        asset = ScopedReference(spaceID: metadata.spaceID, id: EntityID())
        position = try AssetPosition(
            metadata: metadata, asset: asset,
            basis: PositionBasis(
                quantity: ExactDecimal(quantity), ownership: ExactDecimal(ownership),
                cost: cost.map { try Money($0, currency: .usd) }, asOf: CapitalCalculationFixture.date(),
                costPolicy: policy))
    }

    var positionReference: ScopedReference<AssetPosition> {
        ScopedReference(spaceID: metadata.spaceID, id: position.id)
    }

    func movement(
        _ kind: AssetMovementKind, _ quantity: String, day: Int, id: EntityID<AssetMovement> = EntityID()
    ) throws -> AssetMovement {
        try AssetMovement(
            id: id, metadata: metadata, position: positionReference,
            definition: AssetMovementDefinition(
                kind: kind, quantity: ExactDecimal(quantity), date: CapitalCalculationFixture.date(day)))
    }

    func action(
        _ kind: CorporateActionKind, day: Int, id: EntityID<CorporateAction> = EntityID()
    ) throws -> CorporateAction {
        try CorporateAction(
            id: id, metadata: metadata, asset: asset, date: CapitalCalculationFixture.date(day), kind: kind)
    }

    func evaluate(_ input: AssetPositionInput, cutoffDay: Int = 10) throws -> FinancialCalculationResult<AssetHolding> {
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(cutoffDay))
        return try AssetPositionRun.evaluate(input, context: context, currentBasis: context.basis)
    }
}

enum HoldingExpect {
    static func usd(_ amount: String) throws -> ExactQuantity {
        MoneyCalculations.quantity(try Money(amount, currency: .usd))
    }
    static func decimal(_ value: String) throws -> ExactDecimal { try ExactDecimal(value) }
}

struct AssetHoldingTests {
    @Test func disposalWithSuppliedCostReducesQuantityAndBasis() throws {
        let scenario = try HoldingScenario(quantity: "10", cost: "100")
        let sale = try scenario.movement(.disposal, "4", day: 2)
        let input = AssetPositionInput(
            position: scenario.position, movements: [sale], movementCosts: [sale.id: try HoldingExpect.usd("40")])
        let result = try scenario.evaluate(input)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("6")))
        #expect(result.value?.openingBasis == (try HoldingExpect.usd("60")))
        #expect(result.gaps.isEmpty)
    }

    @Test func transferInAndOutMoveQuantityAndSuppliedBasis() throws {
        let scenario = try HoldingScenario(quantity: "2", cost: "20")
        let incoming = try scenario.movement(.transferIn, "3", day: 2)
        let outgoing = try scenario.movement(.transferOut, "2", day: 3)
        let input = AssetPositionInput(
            position: scenario.position, movements: [incoming, outgoing],
            movementCosts: [
                incoming.id: try HoldingExpect.usd("30"), outgoing.id: try HoldingExpect.usd("20"),
            ])
        let result = try scenario.evaluate(input)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("3")))
        #expect(result.value?.openingBasis == (try HoldingExpect.usd("30")))
        #expect(result.gaps.isEmpty)
    }

    @Test func disposalAboveHeldQuantityIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "3", cost: "30")
        let sale = try scenario.movement(.disposal, "4", day: 2)
        #expect(throws: DomainValidationError.outOfRange("holding oversale")) {
            try scenario.evaluate(AssetPositionInput(position: scenario.position, movements: [sale]))
        }
    }

    @Test func suppliedCostAboveKnownBasisIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "10", cost: "100")
        let sale = try scenario.movement(.disposal, "1", day: 2)
        let input = AssetPositionInput(
            position: scenario.position, movements: [sale], movementCosts: [sale.id: try HoldingExpect.usd("150")])
        #expect(throws: DomainValidationError.outOfRange("movement basis cap")) {
            try scenario.evaluate(input)
        }
    }

    @Test(
        arguments: [
            ("preserve", "100", [String]()),
            ("fraction", "50", []),
            ("replacement", "70", []),
            ("replacementUnknown", "-", ["unknown replacement basis"]),
            ("unknown", "-", ["unknown conversion basis"]),
        ])
    func conversionAppliesEachBasisTreatment(name: String, basis: String, gaps: [String]) throws {
        let scenario = try HoldingScenario(quantity: "4", cost: "100")
        let target = ScopedReference<Asset>(spaceID: scenario.metadata.spaceID, id: EntityID())
        let conversion = try scenario.action(.conversion(target: target, ratio: HoldingExpect.decimal("2")), day: 2)
        let treatment: CorporateBasisTreatment
        switch name {
        case "preserve": treatment = .preserve
        case "fraction": treatment = .fraction(try HoldingExpect.decimal("0.5"))
        case "replacement": treatment = .replacement(try HoldingExpect.usd("70"))
        case "replacementUnknown": treatment = .replacement(nil)
        default: treatment = .unknown
        }
        let input = AssetPositionInput(
            position: scenario.position, actions: [conversion], conversionBasis: [conversion.id: treatment])
        let result = try scenario.evaluate(input)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("8")))
        #expect(result.value?.asset == target)
        #expect(result.value?.openingBasis == (basis == "-" ? nil : try HoldingExpect.usd(basis)))
        #expect(result.gaps == gaps)
    }
}
