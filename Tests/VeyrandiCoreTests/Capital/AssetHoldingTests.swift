import Foundation
import Testing
import VeyrandiCore

/// One position with synthetic movements and actions, evaluated through `AssetPositionRun`.
struct HoldingScenario {
    let metadata: RecordMetadata
    let asset: ScopedReference<Asset>
    let assetRecord: Asset
    let position: AssetPosition

    init(
        quantity: String, cost: String? = nil, ownership: String = "1", policy: CostBasisPolicy = .fifo,
        precision: Int = 8
    ) throws {
        metadata = try RecordMetadata(spaceID: SpaceID())
        let id = EntityID<Asset>()
        asset = ScopedReference(spaceID: metadata.spaceID, id: id)
        assetRecord = try CapitalCalculationFixture.assetRecord(metadata, id: id, precision: precision)
        position = try AssetPosition(
            metadata: metadata, asset: asset,
            basis: PositionBasis(
                quantity: ExactDecimal(quantity), ownership: ExactDecimal(ownership),
                cost: cost.map { try Money($0, currency: .usd) }, asOf: CapitalCalculationFixture.date(),
                costPolicy: policy))
    }

    /// A second position of the same asset in the same space.
    func sibling(quantity: String, cost: String? = nil) throws -> AssetPosition {
        try AssetPosition(
            metadata: metadata, asset: asset,
            basis: PositionBasis(
                quantity: ExactDecimal(quantity), cost: cost.map { try Money($0, currency: .usd) },
                asOf: CapitalCalculationFixture.date()))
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
            position: scenario.position, asset: scenario.assetRecord, movements: [sale],
            movementCosts: [sale.id: try HoldingExpect.usd("40")])
        let result = try scenario.evaluate(input)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("6")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("60")))
        #expect(result.gaps.isEmpty)
    }

    @Test func transferInAndOutMoveQuantityAndSuppliedBasis() throws {
        let scenario = try HoldingScenario(quantity: "2", cost: "20")
        let incoming = try scenario.movement(.transferIn, "3", day: 2)
        let outgoing = try scenario.movement(.transferOut, "2", day: 3)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [incoming, outgoing],
            movementCosts: [
                incoming.id: try HoldingExpect.usd("30"), outgoing.id: try HoldingExpect.usd("20"),
            ])
        let result = try scenario.evaluate(input)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("3")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("30")))
        #expect(result.gaps.isEmpty)
    }

    @Test func disposalAboveHeldQuantityIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "3", cost: "30")
        let sale = try scenario.movement(.disposal, "4", day: 2)
        #expect(throws: DomainValidationError.outOfRange("holding oversale")) {
            try scenario.evaluate(
                AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, movements: [sale]))
        }
    }

    @Test func suppliedCostAboveKnownBasisIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "10", cost: "100")
        let sale = try scenario.movement(.disposal, "1", day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [sale],
            movementCosts: [sale.id: try HoldingExpect.usd("150")])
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
            position: scenario.position, asset: scenario.assetRecord, actions: [conversion],
            basisTreatments: [conversion.id: treatment])
        let result = try scenario.evaluate(input)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("8")))
        #expect(result.value?.asset == target)
        #expect(result.value?.currentBasis == (basis == "-" ? nil : try HoldingExpect.usd(basis)))
        #expect(result.gaps == gaps)
    }
}

struct HoldingCorporateActionTests {
    @Test func quantityAdjustmentChangesOnlyTheNamedPosition() throws {
        let scenario = try HoldingScenario(quantity: "5", cost: "50")
        let other = try scenario.sibling(quantity: "5", cost: "50")
        let adjustment = try scenario.action(
            .quantityAdjustment(
                position: scenario.positionReference, increase: false, quantity: HoldingExpect.decimal("1")),
            day: 2)
        let treatments: [EntityID<CorporateAction>: CorporateBasisTreatment] = [adjustment.id: .preserve]
        let named = try scenario.evaluate(
            AssetPositionInput(
                position: scenario.position, asset: scenario.assetRecord, actions: [adjustment],
                basisTreatments: treatments))
        let unnamed = try scenario.evaluate(
            AssetPositionInput(position: other, asset: scenario.assetRecord, actions: [adjustment]))
        #expect(named.value?.quantity == (try HoldingExpect.decimal("4")))
        #expect(unnamed.value?.quantity == (try HoldingExpect.decimal("5")))
        #expect(unnamed.value?.currentBasis == (try HoldingExpect.usd("50")))
    }

    @Test func quantityAdjustmentIncreaseAddsQuantityAndSuppliedCost() throws {
        let scenario = try HoldingScenario(quantity: "4", cost: "100")
        let adjustment = try scenario.action(
            .quantityAdjustment(
                position: scenario.positionReference, increase: true, quantity: HoldingExpect.decimal("2")),
            day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, actions: [adjustment],
            adjustmentCosts: [adjustment.id: try Money("30", currency: .usd)])
        let result = try scenario.evaluate(input)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("6")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("130")))
    }

    @Test func distributionScalesPerUnitAmountByQuantityAndOwnership() throws {
        let scenario = try HoldingScenario(quantity: "10", cost: "100", ownership: "0.5")
        let distribution = try scenario.action(.distribution(perUnit: Money("0.40", currency: .usd)), day: 3)
        let result = try scenario.evaluate(
            AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, actions: [distribution]))
        #expect(
            result.value?.distributions
                == [HoldingDistribution(date: try CapitalCalculationFixture.date(3), value: try HoldingExpect.usd("2"))]
        )
    }

    @Test func distributionIgnoresSameDayAcquisitionAndZeroQuantity() throws {
        let scenario = try HoldingScenario(quantity: "0")
        let distribution = try scenario.action(.distribution(perUnit: Money("0.40", currency: .usd)), day: 2)
        let acquisition = try scenario.movement(.acquisition, "5", day: 2)
        let sameDay = try scenario.evaluate(
            AssetPositionInput(
                position: scenario.position, asset: scenario.assetRecord, movements: [acquisition],
                actions: [distribution],
                movementCosts: [acquisition.id: try HoldingExpect.usd("10")]))
        #expect(sameDay.value?.distributions.isEmpty == true)
        #expect(sameDay.value?.quantity == (try HoldingExpect.decimal("5")))
        let later = try scenario.action(.distribution(perUnit: Money("0.40", currency: .usd)), day: 3)
        let afterwards = try scenario.evaluate(
            AssetPositionInput(
                position: scenario.position, asset: scenario.assetRecord, movements: [acquisition], actions: [later],
                movementCosts: [acquisition.id: try HoldingExpect.usd("10")]))
        #expect(
            afterwards.value?.distributions
                == [HoldingDistribution(date: try CapitalCalculationFixture.date(3), value: try HoldingExpect.usd("2"))]
        )
    }
}

struct HoldingSameDayOrderTests {
    private static let low = UUID(uuidString: "00000000-0000-0000-0000-000000000001")
    private static let high = UUID(uuidString: "00000000-0000-0000-0000-000000000002")

    @Test(arguments: [true, false])
    func sameDayAcquisitionAndDisposalNetOutInEitherIDOrder(acquisitionSortsFirst: Bool) throws {
        let first = EntityID<AssetMovement>(try #require(Self.low))
        let second = EntityID<AssetMovement>(try #require(Self.high))
        let scenario = try HoldingScenario(quantity: "0")
        let acquisition = try scenario.movement(.acquisition, "5", day: 2, id: acquisitionSortsFirst ? first : second)
        let disposal = try scenario.movement(.disposal, "5", day: 2, id: acquisitionSortsFirst ? second : first)
        let result = try scenario.evaluate(
            AssetPositionInput(
                position: scenario.position, asset: scenario.assetRecord, movements: [disposal, acquisition]))
        #expect(result.value?.quantity == (try HoldingExpect.decimal("0")))
    }

    @Test(arguments: [true, false])
    func sameDaySplitAppliesToTheStartOfDayQuantity(actionSortsFirst: Bool) throws {
        let actionID = EntityID<CorporateAction>(try #require(actionSortsFirst ? Self.low : Self.high))
        let movementID = EntityID<AssetMovement>(try #require(actionSortsFirst ? Self.high : Self.low))
        let scenario = try HoldingScenario(quantity: "2", cost: "20")
        let split = try scenario.action(.split(ratio: HoldingExpect.decimal("2")), day: 2, id: actionID)
        let acquisition = try scenario.movement(.acquisition, "3", day: 2, id: movementID)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [acquisition], actions: [split],
            movementCosts: [acquisition.id: try HoldingExpect.usd("30")])
        let result = try scenario.evaluate(input)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("7")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("50")))
    }

    @Test func splitAndQuantityAdjustmentOnOneDateAreRejected() throws {
        let scenario = try HoldingScenario(quantity: "4", cost: "40")
        let split = try scenario.action(.split(ratio: HoldingExpect.decimal("2")), day: 2)
        let adjustment = try scenario.action(
            .quantityAdjustment(
                position: scenario.positionReference, increase: false, quantity: HoldingExpect.decimal("1")),
            day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, actions: [split, adjustment],
            basisTreatments: [adjustment.id: .preserve])
        #expect(throws: DomainValidationError.invalidValue("same-day corporate actions")) {
            try scenario.evaluate(input)
        }
    }
}

extension HoldingCorporateActionTests {
    @Test func corporateQuantityReductionUsesAQuantityAdjustmentDecrease() throws {
        let scenario = try HoldingScenario(quantity: "9", cost: "90")
        let adjustment = try scenario.action(
            .quantityAdjustment(
                position: scenario.positionReference, increase: false, quantity: HoldingExpect.decimal("6")),
            day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, actions: [adjustment],
            basisTreatments: [adjustment.id: .preserve])
        #expect(try scenario.evaluate(input).value?.quantity == (try HoldingExpect.decimal("3")))
    }
}

struct HoldingMovementCostTests {
    private func scalar(_ value: String) throws -> ExactQuantity {
        ExactQuantity(value: ExactRational(try ExactDecimal(value)), unit: .scalar)
    }

    @Test func firstAcquisitionRejectsAScalarCost() throws {
        let scenario = try HoldingScenario(quantity: "0", cost: "0")
        let acquisition = try scenario.movement(.acquisition, "2", day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [acquisition],
            movementCosts: [acquisition.id: try scalar("30")])
        #expect(throws: DomainValidationError.invalidValue("movement basis")) { try scenario.evaluate(input) }
    }

    @Test func firstAcquisitionRejectsACostInAnotherCurrency() throws {
        let scenario = try HoldingScenario(quantity: "0", cost: "0")
        let acquisition = try scenario.movement(.acquisition, "2", day: 2)
        let euro = MoneyCalculations.quantity(try Money("30", currency: .eur))
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [acquisition],
            movementCosts: [acquisition.id: euro])
        #expect(throws: DomainValidationError.currencyMismatch) { try scenario.evaluate(input) }
    }

    @Test func costsInTwoCurrenciesAreRejected() throws {
        let scenario = try HoldingScenario(quantity: "0")
        let first = try scenario.movement(.acquisition, "2", day: 2)
        let second = try scenario.movement(.acquisition, "1", day: 3)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [first, second],
            movementCosts: [
                first.id: try HoldingExpect.usd("20"),
                second.id: MoneyCalculations.quantity(try Money("10", currency: .eur)),
            ])
        #expect(throws: DomainValidationError.currencyMismatch) { try scenario.evaluate(input) }
    }
}

struct HoldingFullDisposalTests {
    @Test(arguments: [AssetMovementKind.disposal, .transferOut])
    func decreaseToZeroRemovesTheWholeBasisWithoutAGap(kind: AssetMovementKind) throws {
        let scenario = try HoldingScenario(quantity: "4", cost: "100")
        let exit = try scenario.movement(kind, "4", day: 2)
        let result = try scenario.evaluate(
            AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, movements: [exit]))
        #expect(result.value?.quantity == (try HoldingExpect.decimal("0")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("0")))
        #expect(result.gaps.isEmpty)
    }

    @Test func suppliedCostEqualToTheBasisIsAccepted() throws {
        let scenario = try HoldingScenario(quantity: "4", cost: "100")
        let sale = try scenario.movement(.disposal, "4", day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [sale],
            movementCosts: [sale.id: try HoldingExpect.usd("100")])
        #expect(try scenario.evaluate(input).value?.currentBasis == (try HoldingExpect.usd("0")))
    }

    @Test func suppliedCostThatDiffersFromTheBasisIsRejected() throws {
        let scenario = try HoldingScenario(quantity: "4", cost: "100")
        let sale = try scenario.movement(.disposal, "4", day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [sale],
            movementCosts: [sale.id: try HoldingExpect.usd("60")])
        #expect(throws: DomainValidationError.invalidValue("movement basis")) { try scenario.evaluate(input) }
    }

    @Test func laterAcquisitionWithCostSetsTheNewBasis() throws {
        let scenario = try HoldingScenario(quantity: "4", cost: "100")
        let sale = try scenario.movement(.disposal, "4", day: 2)
        let purchase = try scenario.movement(.acquisition, "2", day: 3)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, movements: [sale, purchase],
            movementCosts: [purchase.id: try HoldingExpect.usd("30")])
        let result = try scenario.evaluate(input)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("2")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("30")))
        #expect(result.gaps.isEmpty)
    }

    @Test func unknownBasisStaysUnknownWithoutAnExtraGap() throws {
        let scenario = try HoldingScenario(quantity: "4")
        let sale = try scenario.movement(.disposal, "4", day: 2)
        let result = try scenario.evaluate(
            AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, movements: [sale]))
        #expect(result.value?.currentBasis == nil)
        #expect(result.gaps == ["unknown opening basis"])
    }
}

struct HoldingDecreaseBasisTests {
    @Test(arguments: [AssetMovementKind.disposal, .transferOut])
    func averagePolicyReducesTheKnownBasisProRata(kind: AssetMovementKind) throws {
        let scenario = try HoldingScenario(quantity: "4", cost: "100", policy: .average)
        let exit = try scenario.movement(kind, "1", day: 2)
        let result = try scenario.evaluate(
            AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, movements: [exit]))
        #expect(result.value?.quantity == (try HoldingExpect.decimal("3")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("75")))
        #expect(result.gaps.isEmpty)
    }

    @Test(arguments: [CostBasisPolicy.fifo, .selectedLots])
    func lotPoliciesKeepTheBasisUnknownWithAGap(policy: CostBasisPolicy) throws {
        let scenario = try HoldingScenario(quantity: "4", cost: "100", policy: policy)
        let sale = try scenario.movement(.disposal, "1", day: 2)
        let result = try scenario.evaluate(
            AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, movements: [sale]))
        #expect(result.value?.quantity == (try HoldingExpect.decimal("3")))
        #expect(result.value?.currentBasis == nil)
        #expect(result.gaps == ["movement cost not supplied"])
    }

    @Test func averagePolicyStaysUnknownWhenTheBasisIsUnknown() throws {
        let scenario = try HoldingScenario(quantity: "4", policy: .average)
        let sale = try scenario.movement(.disposal, "1", day: 2)
        let result = try scenario.evaluate(
            AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, movements: [sale]))
        #expect(result.value?.currentBasis == nil)
    }

    @Test func averagePolicyIncreaseWithoutCostStaysUnknown() throws {
        let scenario = try HoldingScenario(quantity: "4", cost: "100", policy: .average)
        let purchase = try scenario.movement(.acquisition, "1", day: 2)
        let result = try scenario.evaluate(
            AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, movements: [purchase]))
        #expect(result.value?.currentBasis == nil)
        #expect(result.gaps == ["movement cost not supplied"])
    }
}

struct HoldingQuantityAdjustmentBasisTests {
    private func decrease(
        _ treatment: CorporateBasisTreatment?
    ) throws -> FinancialCalculationResult<AssetHolding> {
        let scenario = try HoldingScenario(quantity: "9", cost: "90")
        let adjustment = try scenario.action(
            .quantityAdjustment(
                position: scenario.positionReference, increase: false, quantity: HoldingExpect.decimal("6")),
            day: 2)
        let treatments = treatment.map { [adjustment.id: $0] } ?? [:]
        return try scenario.evaluate(
            AssetPositionInput(
                position: scenario.position, asset: scenario.assetRecord, actions: [adjustment],
                basisTreatments: treatments))
    }

    @Test func preserveKeepsTheTotalBasis() throws {
        let result = try decrease(.preserve)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("3")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("90")))
        #expect(result.gaps.isEmpty)
    }

    @Test func fractionScalesTheBasis() throws {
        let result = try decrease(.fraction(HoldingExpect.decimal("0.5")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("45")))
    }

    @Test func replacementSetsTheBasis() throws {
        let result = try decrease(.replacement(HoldingExpect.usd("20")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("20")))
        #expect(result.gaps.isEmpty)
    }

    @Test(arguments: [CorporateBasisTreatment?.none, .some(.unknown)])
    func missingOrUnknownTreatmentLeavesTheBasisUnknown(treatment: CorporateBasisTreatment?) throws {
        let result = try decrease(treatment)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("3")))
        #expect(result.value?.currentBasis == nil)
        #expect(result.gaps == ["unknown adjustment basis"])
    }

    @Test func increaseOnAnEmptyPositionAdoptsTheSuppliedCost() throws {
        let scenario = try HoldingScenario(quantity: "0")
        let adjustment = try scenario.action(
            .quantityAdjustment(
                position: scenario.positionReference, increase: true, quantity: HoldingExpect.decimal("2")),
            day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, actions: [adjustment],
            adjustmentCosts: [adjustment.id: try Money("30", currency: .usd)])
        let result = try scenario.evaluate(input)
        #expect(result.value?.quantity == (try HoldingExpect.decimal("2")))
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("30")))
        #expect(result.gaps.isEmpty)
    }

    @Test func increaseWithoutCostLeavesTheBasisUnknown() throws {
        let scenario = try HoldingScenario(quantity: "4", cost: "100")
        let adjustment = try scenario.action(
            .quantityAdjustment(
                position: scenario.positionReference, increase: true, quantity: HoldingExpect.decimal("2")),
            day: 2)
        let result = try scenario.evaluate(
            AssetPositionInput(position: scenario.position, asset: scenario.assetRecord, actions: [adjustment]))
        #expect(result.value?.currentBasis == nil)
        #expect(result.gaps == ["unknown adjustment basis"])
    }

    @Test func decreaseToZeroRemovesTheBasisWhateverTheTreatment() throws {
        let scenario = try HoldingScenario(quantity: "9", cost: "90")
        let adjustment = try scenario.action(
            .quantityAdjustment(
                position: scenario.positionReference, increase: false, quantity: HoldingExpect.decimal("9")),
            day: 2)
        let input = AssetPositionInput(
            position: scenario.position, asset: scenario.assetRecord, actions: [adjustment],
            basisTreatments: [adjustment.id: .preserve])
        let result = try scenario.evaluate(input)
        #expect(result.value?.currentBasis == (try HoldingExpect.usd("0")))
        #expect(result.gaps.isEmpty)
    }
}
