import Foundation
import Testing

@testable import VeyrandiCore

/// Whole-number allocation cases worked by hand: values 60 and 40 with targets 0.5 and 0.5 give weights 0.6 and
/// 0.4, differences 0.1 and -0.1, and rebalance values -10 and 10.
struct PortfolioAllocationTests {
    let metadata: RecordMetadata
    let context: FinancialCalculationContext

    init() throws {
        metadata = try RecordMetadata(spaceID: SpaceID())
        context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
    }

    func asset() -> ScopedReference<Asset> { ScopedReference(spaceID: metadata.spaceID, id: EntityID()) }

    /// One unit of the asset valued at `price` USD.
    func valuation(_ asset: ScopedReference<Asset>, price: String) throws -> AssetValuation {
        let position = try AssetPosition(
            metadata: metadata, asset: asset,
            basis: PositionBasis(
                quantity: ExactDecimal("1"), cost: Money(price, currency: .usd), asOf: CapitalCalculationFixture.date())
        )
        let holding = try #require(
            AssetPositionRun.evaluate(
                AssetPositionInput(
                    position: position, asset: CapitalCalculationFixture.assetRecord(metadata, id: asset.id)),
                context: context, currentBasis: context.basis
            ).value)
        let quote = try PriceObservation(
            metadata: metadata, asset: asset,
            basis: PriceBasis(
                unitPrice: Money(price, currency: .usd), financialDate: CapitalCalculationFixture.date(),
                observedAt: Date(timeIntervalSince1970: 1), origin: .manual))
        return try #require(
            ValuationEngine.evaluate(
                holding: holding, quotes: [quote],
                policy: ValuationQuotePolicy(asOfInstant: Date(timeIntervalSince1970: 2)),
                context: context, currentBasis: context.basis
            ).value)
    }

    func allocate(
        _ valuations: [AssetValuation], targets: [PortfolioAllocationTarget],
        unpriced: [ScopedReference<Asset>] = []
    ) throws -> FinancialCalculationResult<PortfolioAllocation> {
        try PortfolioAllocationEngine.evaluate(
            valuations: valuations, targets: targets, unpriced: unpriced, context: context,
            currentBasis: context.basis)
    }

    func target(_ asset: ScopedReference<Asset>, _ weight: String) throws -> PortfolioAllocationTarget {
        try PortfolioAllocationTarget(asset: asset, weight: ExactDecimal(weight))
    }

    func rational(_ value: String) throws -> ExactRational { try ExactRational(ExactDecimal(value)) }

    @Test func unequalHoldingsGiveWeightDifferenceAndRebalanceValue() throws {
        let first = asset()
        let second = asset()
        let result = try allocate(
            [valuation(first, price: "60"), valuation(second, price: "40")],
            targets: [target(first, "0.5"), target(second, "0.5")])
        let allocation = try #require(result.value)
        #expect(result.gaps.isEmpty)
        #expect(allocation.total.value == (try rational("100")))
        let one = try #require(allocation.lines.first { $0.asset == first })
        #expect(one.currentValue.value == (try rational("60")))
        #expect(one.currentWeight == (try rational("0.6")))
        #expect(one.difference == (try rational("0.1")))
        #expect(one.rebalanceValue.value == (try rational("-10")))
        let two = try #require(allocation.lines.first { $0.asset == second })
        #expect(two.currentWeight == (try rational("0.4")))
        #expect(two.difference == (try rational("-0.1")))
        #expect(two.rebalanceValue.value == (try rational("10")))
    }

    @Test func unequalTargetsShiftTheRebalanceValue() throws {
        let first = asset()
        let second = asset()
        let result = try allocate(
            [valuation(first, price: "60"), valuation(second, price: "40")],
            targets: [target(first, "0.75"), target(second, "0.25")])
        let allocation = try #require(result.value)
        let one = try #require(allocation.lines.first { $0.asset == first })
        #expect(one.difference == (try rational("-0.15")))
        #expect(one.rebalanceValue.value == (try rational("15")))
        let two = try #require(allocation.lines.first { $0.asset == second })
        #expect(two.difference == (try rational("0.15")))
        #expect(two.rebalanceValue.value == (try rational("-15")))
    }

    @Test func heldAssetWithoutTargetIsSoldDown() throws {
        let held = asset()
        let wanted = asset()
        let result = try allocate(
            [valuation(held, price: "30"), valuation(wanted, price: "70")], targets: [target(wanted, "1")])
        let line = try #require(result.value?.lines.first { $0.asset == held })
        #expect(line.targetWeight == .zero)
        #expect(line.rebalanceValue.value == (try rational("-30")))
    }

    @Test func zeroTotalGivesAGapAndNoValue() throws {
        let only = asset()
        let result = try allocate([valuation(only, price: "0")], targets: [target(only, "1")])
        #expect(result.value == nil)
        #expect(result.gaps == ["zero portfolio total"])
    }

    @Test func targetsNotSummingToOneThrow() throws {
        let first = asset()
        let second = asset()
        let valuations = try [valuation(first, price: "60"), valuation(second, price: "40")]
        #expect(throws: DomainValidationError.self) {
            try allocate(valuations, targets: [target(first, "0.5"), target(second, "0.4")])
        }
    }

    @Test func negativeValuationThrows() throws {
        let only = asset()
        let good = try valuation(only, price: "10")
        let negative = AssetValuation(
            context: good.context, holding: good.holding, quote: good.quote,
            originalValue: good.originalValue,
            reportingValue: ExactQuantity(value: try rational("-5"), unit: .money(.usd)))
        #expect(throws: DomainValidationError.self) { try allocate([negative], targets: [target(only, "1")]) }
    }

    @Test func targetWithoutAValuationGivesAGapAndNoValue() throws {
        let priced = asset()
        let missing = asset()
        let result = try allocate(
            [valuation(priced, price: "60")], targets: [target(priced, "0.5"), target(missing, "0.5")])
        #expect(result.value == nil)
        #expect(result.gaps == ["missing portfolio valuation \(missing.id.rawValue.uuidString)"])
    }

    @Test func listedUnpricedHoldingGivesAGapAndNoWeights() throws {
        let priced = asset()
        let unpriced = asset()
        let result = try allocate(
            [valuation(priced, price: "60")], targets: [target(priced, "1")], unpriced: [unpriced])
        #expect(result.value == nil)
        #expect(result.gaps == ["missing portfolio valuation \(unpriced.id.rawValue.uuidString)"])
    }

    @Test func fullyPricedAllocationIgnoresAnEmptyUnpricedList() throws {
        let first = asset()
        let second = asset()
        let result = try allocate(
            [valuation(first, price: "60"), valuation(second, price: "40")],
            targets: [target(first, "0.5"), target(second, "0.5")], unpriced: [])
        #expect(result.gaps.isEmpty)
        #expect(result.value?.lines.count == 2)
    }

    @Test func unpricedAssetOfAnotherSpaceThrows() throws {
        let only = asset()
        let foreign = ScopedReference<Asset>(spaceID: SpaceID(), id: EntityID())
        let valuations = try [valuation(only, price: "10")]
        #expect(throws: DomainValidationError.self) {
            try allocate(valuations, targets: [target(only, "1")], unpriced: [foreign])
        }
    }
}
