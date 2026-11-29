import Testing
import VeyrandiCore

struct LifeTimeTests {
    private let fixture: AnalyticsFixture
    private let january: FinancialDate
    private let february: FinancialDate

    init() throws {
        fixture = try AnalyticsFixture()
        january = try FinancialDate(year: 2026, month: 1, day: 15)
        february = try FinancialDate(year: 2026, month: 2, day: 15)
    }

    private func eur(_ value: String) throws -> Money { try Money(value, currency: .eur) }

    private func hourly(_ value: String, from day: FinancialDate) throws -> LifeTimePayTerms {
        LifeTimePayTerms(
            starts: day, definition: try PayDefinition(basis: .hourly(eur(value)), adjustments: PayAdjustments()))
    }

    private func raisedJob() throws -> LifeTimeBasis {
        .job([
            try hourly("20", from: FinancialDate(year: 2026, month: 2, day: 1)),
            try hourly("10", from: FinancialDate(year: 2026, month: 1, day: 1)),
        ])
    }

    private func context(quoteOn day: FinancialDate) throws -> FinancialCalculationContext {
        let quote = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.8"),
            provenance: RateProvenance(source: "accepted", date: day))
        return try FinancialCalculationContext(
            basis: fixture.context.basis, cutoff: fixture.context.cutoff, reportingCurrency: .eur, rates: [quote])
    }

    @Test func rateInBothDirections() throws {
        let rate = try LifeTimeEngine.rate(.rate(fixture.money("20")), on: january).get()
        #expect(try rate.minutesForOneUnit() == fixture.rational("3"))
        #expect(try rate.amount(forHours: .one).value == fixture.rational("20"))
        #expect(rate.currency == .usd)
    }

    @Test func ninetyMinutesConvertToThirty() throws {
        let rate = try LifeTimeEngine.rate(.rate(fixture.money("20")), on: january).get()
        let amount = try rate.amount(forHours: fixture.rational("1.5"))
        #expect(try amount == ExactQuantity(value: fixture.rational("30"), unit: .money(.usd)))
    }

    @Test func anEnteredRateOfTwentyGivesSixHoursForACostOfOneHundredTwenty() throws {
        let result = try LifeTimeEngine.equivalent(
            of: fixture.money("120"), basis: .rate(fixture.money("20")), on: january, context: fixture.context)
        #expect(try result.get().hours == fixture.rational("6"))
        #expect(try result.get().rate.quote == nil)
    }

    @Test func noBasisOrANonpositiveRateIsUnavailable() throws {
        #expect(try LifeTimeEngine.rate(nil, on: january) == .failure(.noBasis))
        #expect(try LifeTimeEngine.rate(.rate(fixture.money("0")), on: january) == .failure(.noNetPay))
        #expect(try LifeTimeEngine.rate(.rate(fixture.money("-5")), on: january) == .failure(.noNetPay))
        let result = try LifeTimeEngine.equivalent(
            of: fixture.money("120"), basis: nil, on: january, context: fixture.context)
        #expect(result == .failure(.noBasis))
    }

    @Test func oneDayOfLifeIsTwentyFourHours() throws {
        let month = try LifeTimeEngine.equivalent(
            of: fixture.money("4800"), basis: .rate(fixture.money("20")), on: january, context: fixture.context)
        #expect(try LifeTimeEngine.days(month.get().hours) == fixture.rational("10"))
        let debt = try LifeTimeEngine.equivalent(
            of: fixture.money("-480"), basis: .rate(fixture.money("20")), on: january, context: fixture.context)
        #expect(try LifeTimeEngine.days(debt.get().hours) == fixture.rational("-1"))
    }

    @Test func payInAnotherCurrencyUsesTheQuoteOfThePurchaseDate() throws {
        let context = try context(quoteOn: january)
        let result = try LifeTimeEngine.equivalent(
            of: eur("100"), basis: .rate(fixture.money("20")), on: january, context: context
        ).get()
        #expect(try result.rate.perHour == fixture.rational("16"))
        #expect(result.rate.currency == .eur)
        #expect(try result.hours == fixture.rational("6.25"))
        #expect(result.rate.quote?.provenance.source == "accepted")
        #expect(result.rate.quote?.provenance.date == january)
    }

    @Test func aLaterQuoteDoesNotChangeThePurchaseEquivalent() throws {
        let later = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: RateProvenance(source: "accepted", date: february))
        let base = try context(quoteOn: january)
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.cutoff, reportingCurrency: .eur, rates: base.rates + [later])
        let result = try LifeTimeEngine.equivalent(
            of: eur("100"), basis: .rate(fixture.money("20")), on: january, context: context)
        #expect(try result.get().hours == fixture.rational("6.25"))
    }

    @Test func aMissingOrFutureQuoteLeavesNoCompleteTimeTotal() throws {
        let pair = CurrencyPair(source: .usd, destination: .eur)
        let basis = LifeTimeBasis.rate(try fixture.money("20"))
        let future = try LifeTimeEngine.equivalent(
            of: eur("100"), basis: basis, on: january, context: context(quoteOn: february))
        #expect(future == .failure(.missingQuote(pair, date: january)))
        let none = try LifeTimeEngine.equivalent(of: eur("100"), basis: basis, on: january, context: fixture.context)
        #expect(none == .failure(.missingQuote(pair, date: january)))
        let known = try LifeTimeEngine.equivalent(
            of: fixture.money("120"), basis: basis, on: january, context: fixture.context)
        #expect(try LifeTimeEngine.total([known, future]) == nil)
        #expect(try LifeTimeEngine.total([known]) == fixture.rational("6"))
    }

    @Test func eachPurchaseUsesThePayOfItsDateAndTheReportSumsThem() throws {
        let job = try raisedJob()
        let first = try LifeTimeEngine.equivalent(of: eur("120"), basis: job, on: january, context: fixture.context)
        let second = try LifeTimeEngine.equivalent(of: eur("120"), basis: job, on: february, context: fixture.context)
        #expect(try first.get().hours == fixture.rational("12"))
        #expect(try second.get().hours == fixture.rational("6"))
        #expect(try LifeTimeEngine.total([first, second]) == fixture.rational("18"))
    }

    @Test func aFullRefundAfterTheRaiseReversesTheOriginalTwelveHours() throws {
        let job = try raisedJob()
        let purchase = try LifeTimeEngine.equivalent(of: eur("120"), basis: job, on: january, context: fixture.context)
        let refund = try LifeTimeEngine.equivalent(of: eur("-120"), basis: job, on: january, context: fixture.context)
        #expect(try refund.get().hours == fixture.rational("-12"))
        #expect(try LifeTimeEngine.total([purchase, refund]) == .zero)
    }

    @Test func theTotalRoundsNothingBeforeTheSum() throws {
        let basis = LifeTimeBasis.rate(try fixture.money("3"))
        let parts = try (0..<3).map { _ in
            try LifeTimeEngine.equivalent(of: fixture.money("1"), basis: basis, on: january, context: fixture.context)
        }
        #expect(try LifeTimeEngine.total(parts) == .one)
    }

    @Test func fixedPayNeedsReferenceHours() throws {
        let fixed = try PayDefinition(basis: .fixed(eur("3200")), adjustments: PayAdjustments())
        let start = try FinancialDate(year: 2026, month: 1, day: 1)
        let missing = LifeTimeBasis.job([LifeTimePayTerms(starts: start, definition: fixed)])
        #expect(try LifeTimeEngine.rate(missing, on: january) == .failure(.noReferenceHours))
        let stated = LifeTimeBasis.job([
            LifeTimePayTerms(starts: start, definition: fixed, referenceHours: try ExactDecimal("160"))
        ])
        let result = try LifeTimeEngine.equivalent(of: eur("120"), basis: stated, on: january, context: fixture.context)
        #expect(try result.get().hours == fixture.rational("6"))
    }

    @Test func aJobWithoutTermsOrNetPayOnTheDateIsUnavailable() throws {
        let start = try FinancialDate(year: 2026, month: 2, day: 1)
        #expect(try LifeTimeEngine.rate(.job([hourly("20", from: start)]), on: january) == .failure(.noTerms))
        let deducted = try PayDefinition(
            basis: .hourly(eur("20")), adjustments: PayAdjustments(userDeductionRate: ExactDecimal("1")))
        let basis = LifeTimeBasis.job([LifeTimePayTerms(starts: start, definition: deducted)])
        #expect(try LifeTimeEngine.rate(basis, on: february) == .failure(.noNetPay))
    }

    @Test func netPayUsesTheDeductionOfTheTerms() throws {
        let definition = try PayDefinition(
            basis: .hourly(eur("25")), adjustments: PayAdjustments(userDeductionRate: ExactDecimal("0.2")))
        let basis = LifeTimeBasis.job([LifeTimePayTerms(starts: january, definition: definition)])
        let result = try LifeTimeEngine.equivalent(of: eur("120"), basis: basis, on: january, context: fixture.context)
        #expect(try result.get().hours == fixture.rational("6"))
    }

    @Test func piecePayAndZeroReferenceHoursFollowTheFixedPayRule() throws {
        let piece = try PayDefinition(basis: .piece(eur("80"), unitName: "order"), adjustments: PayAdjustments())
        let stated = LifeTimeBasis.job([
            LifeTimePayTerms(starts: january, definition: piece, referenceHours: try ExactDecimal("4"))
        ])
        let result = try LifeTimeEngine.equivalent(of: eur("120"), basis: stated, on: january, context: fixture.context)
        #expect(try result.get().hours == fixture.rational("6"))
        let zero = LifeTimeBasis.job([LifeTimePayTerms(starts: january, definition: piece, referenceHours: .zero)])
        #expect(try LifeTimeEngine.rate(zero, on: january) == .failure(.noReferenceHours))
    }

    @Test func aJobInAnotherCurrencyUsesAQuoteStoredInTheReverseDirection() throws {
        let quote = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("1.25"),
            provenance: RateProvenance(source: "accepted", date: january))
        let context = try FinancialCalculationContext(
            basis: fixture.context.basis, cutoff: fixture.context.cutoff, reportingCurrency: .eur, rates: [quote])
        let definition = try PayDefinition(basis: .hourly(fixture.money("20")), adjustments: PayAdjustments())
        let job = LifeTimeBasis.job([LifeTimePayTerms(starts: january, definition: definition)])
        let result = try LifeTimeEngine.equivalent(of: eur("100"), basis: job, on: january, context: context).get()
        #expect(try result.rate.perHour == fixture.rational("16"))
        #expect(try result.hours == fixture.rational("6.25"))
    }

    @Test func aTotalWithNoRecordsIsZero() throws {
        #expect(try LifeTimeEngine.total([]) == .zero)
    }

    @Test func aRateConvertsOnlyAmountsInItsCurrency() throws {
        let rate = try LifeTimeEngine.rate(.rate(fixture.money("20")), on: january).get()
        #expect(throws: DomainValidationError.self) { try rate.hours(for: eur("100")) }
    }
}
