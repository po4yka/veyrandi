import Foundation
import Testing
import VeyrandiCore

struct AssetValuationCalculationTests {
    @Test func unknownOpeningCostRetainsCoverageGap() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata, cost: nil)
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
        let result = try AssetPositionRun.evaluate(
            AssetPositionInput(
                position: position, asset: CapitalCalculationFixture.assetRecord(metadata, id: position.asset.id)),
            context: context,
            currentBasis: context.basis)
        #expect(!result.gaps.isEmpty)
    }
    @Test func allocationRejectsDuplicatePositionValuation() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata)
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
        let holding = try #require(
            AssetPositionRun.evaluate(
                AssetPositionInput(
                    position: position, asset: CapitalCalculationFixture.assetRecord(metadata, id: position.asset.id)),
                context: context,
                currentBasis: context.basis
            ).value)
        let quote = try PriceObservation(
            metadata: metadata, asset: position.asset,
            basis: PriceBasis(
                unitPrice: Money("50", currency: .usd), financialDate: CapitalCalculationFixture.date(),
                observedAt: Date(timeIntervalSince1970: 1), origin: .manual))
        let valuation = try #require(
            ValuationEngine.evaluate(
                holding: holding, quotes: [quote],
                policy: ValuationQuotePolicy(asOfInstant: Date(timeIntervalSince1970: 2)), context: context,
                currentBasis: context.basis
            ).value)
        #expect(throws: DomainValidationError.self) {
            try PortfolioAllocationEngine.evaluate(
                valuations: [valuation, valuation],
                targets: [PortfolioAllocationTarget(asset: position.asset, weight: .one)], unpriced: [],
                context: context, currentBasis: context.basis)
        }
    }
}

extension AssetValuationCalculationTests {
    @Test func splitAndOwnedValueKeepTheirSeparateMeaning() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let asset = ScopedReference<Asset>(spaceID: metadata.spaceID, id: EntityID())
        let position = try AssetPosition(
            metadata: metadata, asset: asset,
            basis: PositionBasis(
                quantity: ExactDecimal("2"), ownership: ExactDecimal("0.5"),
                cost: Money("100", currency: .usd), asOf: CapitalCalculationFixture.date()))
        let action = try CorporateAction(
            metadata: metadata, asset: asset, date: CapitalCalculationFixture.date(2),
            kind: .split(ratio: ExactDecimal("2")))
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
        let holding = try #require(
            AssetPositionRun.evaluate(
                AssetPositionInput(
                    position: position, asset: CapitalCalculationFixture.assetRecord(metadata, id: position.asset.id),
                    actions: [action]),
                context: context, currentBasis: context.basis
            ).value)
        #expect(holding.quantity == (try ExactDecimal("4")))
        #expect(holding.currentBasis?.value == ExactRational(try ExactDecimal("100")))
        let quote = try PriceObservation(
            metadata: metadata, asset: asset,
            basis: PriceBasis(
                unitPrice: Money("50", currency: .usd), financialDate: CapitalCalculationFixture.date(2),
                observedAt: Date(timeIntervalSince1970: 1), origin: .manual))
        let value = try ValuationEngine.evaluate(
            holding: holding, quotes: [quote],
            policy: ValuationQuotePolicy(asOfInstant: Date(timeIntervalSince1970: 2)), context: context,
            currentBasis: context.basis)
        #expect(value.value?.reportingValue?.value == ExactRational(try ExactDecimal("100")))
        #expect(value.value?.quote == quote)
    }
    @Test func staleProviderPriceIsUnavailable() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata)
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
        let holding = try #require(
            AssetPositionRun.evaluate(
                AssetPositionInput(
                    position: position, asset: CapitalCalculationFixture.assetRecord(metadata, id: position.asset.id)),
                context: context, currentBasis: context.basis
            ).value)
        let quote = try PriceObservation(
            metadata: metadata, asset: position.asset,
            basis: PriceBasis(
                unitPrice: Money("50", currency: .usd), financialDate: CapitalCalculationFixture.date(),
                observedAt: Date(timeIntervalSince1970: 1), origin: .provider(identifier: "feed", vintage: "one")))
        let value = try ValuationEngine.evaluate(
            holding: holding, quotes: [quote],
            policy: ValuationQuotePolicy(
                asOfInstant: Date(timeIntervalSince1970: 100), maximumAgeBySource: ["feed": 10]),
            context: context, currentBasis: context.basis)
        #expect(value.value == nil)
        #expect(!value.gaps.isEmpty)
    }
}

extension AssetValuationCalculationTests {
    @Test func knownAcquisitionIntoEmptyPositionDoesNotInventUnknownBasis() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata, quantity: "0", cost: nil)
        let movement = try AssetMovement(
            metadata: metadata,
            position: ScopedReference(spaceID: metadata.spaceID, id: position.id),
            definition: AssetMovementDefinition(
                kind: .acquisition, quantity: ExactDecimal("2"),
                date: CapitalCalculationFixture.date(2)))
        let cost = MoneyCalculations.quantity(try Money("4", currency: .usd))
        let input = try AssetPositionInput(
            position: position, asset: CapitalCalculationFixture.assetRecord(metadata, id: position.asset.id),
            movements: [movement], movementCosts: [movement.id: cost])
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
        let result = try AssetPositionRun.evaluate(input, context: context, currentBasis: context.basis)
        #expect(result.value?.currentBasis == cost)
        #expect(result.gaps.isEmpty)
    }
}

extension AssetValuationCalculationTests {
    @Test func allocationRetainsValuationInputsAndRequiresTheSameExchangePolicy() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let position = try CapitalCalculationFixture.position(metadata)
        let context = try CapitalCalculationFixture.context(
            metadata: metadata, cutoff: CapitalCalculationFixture.date(2))
        let holding = try #require(
            AssetPositionRun.evaluate(
                AssetPositionInput(
                    position: position, asset: CapitalCalculationFixture.assetRecord(metadata, id: position.asset.id)),
                context: context, currentBasis: context.basis
            ).value)
        let quote = try PriceObservation(
            metadata: metadata, asset: position.asset,
            basis: PriceBasis(
                unitPrice: Money("50", currency: .usd), financialDate: CapitalCalculationFixture.date(),
                observedAt: Date(timeIntervalSince1970: 1), origin: .manual))
        let valuation = try #require(
            ValuationEngine.evaluate(
                holding: holding, quotes: [quote],
                policy: ValuationQuotePolicy(asOfInstant: Date(timeIntervalSince1970: 2)),
                context: context, currentBasis: context.basis
            ).value)
        let targets = try [PortfolioAllocationTarget(asset: position.asset, weight: .one)]
        let result = try PortfolioAllocationEngine.evaluate(
            valuations: [valuation], targets: targets, unpriced: [], context: context, currentBasis: context.basis)
        #expect(result.context.inputs == valuation.context.inputs)
        #expect(result.context.inputs.count == 3)
        let foreignQuote = try PriceObservation(
            metadata: metadata, asset: position.asset,
            basis: PriceBasis(
                unitPrice: Money("50", currency: .eur), financialDate: CapitalCalculationFixture.date(),
                observedAt: Date(timeIntervalSince1970: 1), origin: .manual))
        let missingFX = try #require(
            ValuationEngine.evaluate(
                holding: holding, quotes: [foreignQuote],
                policy: ValuationQuotePolicy(asOfInstant: Date(timeIntervalSince1970: 2)),
                context: context, currentBasis: context.basis
            ).value)
        let unavailable = try PortfolioAllocationEngine.evaluate(
            valuations: [missingFX], targets: targets, unpriced: [], context: context, currentBasis: context.basis)
        #expect(unavailable.value == nil)
        #expect(unavailable.context.inputs == missingFX.context.inputs)
        let changedPolicy = try context.applying(exchangePolicy: ExchangeSelectionPolicy(maximumAgeDays: 1))
        #expect(throws: DomainValidationError.self) {
            try PortfolioAllocationEngine.evaluate(
                valuations: [valuation], targets: targets, unpriced: [], context: changedPolicy,
                currentBasis: context.basis)
        }
    }
}
