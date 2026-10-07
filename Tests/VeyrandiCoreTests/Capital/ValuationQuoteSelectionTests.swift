import Foundation
import Testing
import VeyrandiCore

/// Quote selection with several quotes for one holding of quantity 2. Values are worked by hand: owned value is
/// 2 times the chosen unit price. The cutoff is January 5, 2026 and the policy instant is second 100.
struct ValuationQuoteSelectionTests {
    let scenario: HoldingScenario
    let context: FinancialCalculationContext
    let holding: AssetHolding
    let asOf = Date(timeIntervalSince1970: 100)

    init(rates: [ExchangeRateBasis] = []) throws {
        scenario = try HoldingScenario(quantity: "2", cost: "10")
        let base = try CapitalCalculationFixture.context(
            metadata: scenario.metadata, cutoff: CapitalCalculationFixture.date(5))
        context = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.cutoff, reportingCurrency: .usd, rates: rates)
        holding = try #require(
            AssetPositionRun.evaluate(
                AssetPositionInput(position: scenario.position, asset: scenario.assetRecord),
                context: context, currentBasis: context.basis
            ).value)
    }

    func quote(
        _ price: String, day: Int, observed: Double = 1, currency: Currency = .usd, expires: Double? = nil,
        origin: PriceOrigin = .manual
    ) throws -> PriceObservation {
        try PriceObservation(
            metadata: scenario.metadata, asset: scenario.asset,
            basis: PriceBasis(
                unitPrice: Money(price, currency: currency), financialDate: CapitalCalculationFixture.date(day),
                observedAt: Date(timeIntervalSince1970: observed),
                expiresAt: expires.map { Date(timeIntervalSince1970: $0) }, origin: origin))
    }

    func provider(_ price: String, day: Int, observed: Double = 90) throws -> PriceObservation {
        try quote(price, day: day, observed: observed, origin: .provider(identifier: "feed", vintage: "one"))
    }

    func value(
        _ quotes: [PriceObservation], manualFirst: Bool = true, explicit: PriceObservation? = nil
    ) throws -> FinancialCalculationResult<AssetValuation> {
        let policy = try ValuationQuotePolicy(
            asOfInstant: asOf, maximumAgeBySource: ["feed": 1000], manualFirst: manualFirst,
            explicitQuote: explicit.map { ScopedReference(spaceID: scenario.metadata.spaceID, id: $0.id) })
        return try ValuationEngine.evaluate(
            holding: holding, quotes: quotes, policy: policy, context: context, currentBasis: context.basis)
    }

    @Test func manualQuoteBeatsAnewerProviderQuote() throws {
        let manual = try quote("10", day: 1)
        let result = try value([provider("20", day: 4), manual])
        #expect(result.value?.quote == manual)
        #expect(result.value?.reportingValue == (try HoldingExpect.usd("20")))
    }

    @Test func withoutManualFirstTheNewerProviderQuoteWins() throws {
        let newer = try provider("20", day: 4)
        let result = try value([quote("10", day: 1), newer], manualFirst: false)
        #expect(result.value?.quote == newer)
        #expect(result.value?.reportingValue == (try HoldingExpect.usd("40")))
    }

    @Test func explicitQuoteBeatsANewerQuote() throws {
        let older = try quote("10", day: 1)
        let result = try value([older, quote("20", day: 4)], explicit: older)
        #expect(result.value?.quote == older)
        #expect(result.value?.reportingValue == (try HoldingExpect.usd("20")))
    }

    @Test func explicitQuoteThatIsNotEligibleGivesAGap() throws {
        let future = try quote("99", day: 9)
        let result = try value([quote("10", day: 1), future], explicit: future)
        #expect(result.value == nil)
        #expect(result.gaps == ["missing or stale price"])
    }

    @Test func newerFinancialDateWins() throws {
        let newer = try quote("30", day: 3)
        let result = try value([quote("10", day: 1), newer, quote("20", day: 2)])
        #expect(result.value?.quote == newer)
        #expect(result.value?.reportingValue == (try HoldingExpect.usd("60")))
    }

    @Test func laterObservationWinsOnTheSameFinancialDate() throws {
        let later = try quote("30", day: 3, observed: 50)
        let result = try value([quote("10", day: 3, observed: 20), later])
        #expect(result.value?.quote == later)
    }

    @Test func conflictingPricesObservedTogetherThrow() throws {
        let quotes = try [quote("10", day: 3), quote("11", day: 3)]
        #expect(throws: DomainValidationError.self) { try value(quotes) }
    }

    @Test func expiredQuoteIsIgnored() throws {
        let valid = try quote("10", day: 1)
        let result = try value([quote("50", day: 2, expires: 10), valid])
        #expect(result.value?.quote == valid)
        let onlyExpired = try value([quote("50", day: 2, expires: 10)])
        #expect(onlyExpired.value == nil)
        #expect(onlyExpired.gaps == ["missing or stale price"])
    }

    @Test func quotesDatedAfterTheCutoffOrObservedAfterThePolicyInstantAreIgnored() throws {
        let valid = try quote("10", day: 3)
        let result = try value([quote("99", day: 9), quote("98", day: 4, observed: 200), valid])
        #expect(result.value?.quote == valid)
    }

    @Test func foreignQuoteConvertsWithTheCapturedRateAndFeedsNetWorth() throws {
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("1.2"),
            provenance: RateProvenance(source: "manual", date: CapitalCalculationFixture.date(), manualOverride: true))
        let converted = try ValuationQuoteSelectionTests(rates: [rate])
        let result = try converted.value([converted.quote("50", day: 1, currency: .eur)])
        let valuation = try #require(result.value)
        #expect(
            valuation.originalValue == ExactQuantity(value: try ExactRational(ExactDecimal("100")), unit: .money(.eur)))
        #expect(valuation.reportingValue == (try HoldingExpect.usd("120")))
        let positions = try [
            EconomicPosition(
                identity: "holding", spaceID: converted.scenario.metadata.spaceID, kind: .ownedAsset,
                value: valuation.reportingValue),
            EconomicPosition(
                identity: "cash", spaceID: converted.scenario.metadata.spaceID, kind: .signedCash,
                value: HoldingExpect.usd("30")),
        ]
        let worth = try NetWorthEngine.evaluate(
            positions, context: converted.context, currentBasis: converted.context.basis)
        #expect(worth.value?.knownTotal == (try HoldingExpect.usd("150")))
        #expect(worth.gaps.isEmpty)
    }

    @Test func foreignQuoteWithoutARateGivesAGapAndNoReportingValue() throws {
        let result = try value([quote("50", day: 1, currency: .eur)])
        #expect(result.value?.reportingValue == nil)
        #expect(result.gaps == ["missing valuation FX"])
    }
}
