import Testing
import VeyrandiCore

struct FinancialEquivalentTests {
    @Test func multipleJobsUseTotalHoursAndEarnings() throws {
        let fixture = try AnalyticsFixture()
        let jobs = try [
            EarningsBasis(
                period: fixture.range(0, 30), netIncome: fixture.money("100"), matchedHours: fixture.rational("10")),
            EarningsBasis(
                period: fixture.range(0, 30), netIncome: fixture.money("900"), matchedHours: fixture.rational("30")),
        ]
        let result = try FinancialEquivalentEngine.earning(
            context: fixture.context,
            current: fixture.context.basis, cost: fixture.money("100"), earnings: jobs)
        #expect(try result.value?.workHours == fixture.rational("4"))
        #expect(try result.value?.incomePeriods == fixture.rational("0.1"))
    }
    @Test func missingHoursPreserveKnownIncomeEquivalent() throws {
        let fixture = try AnalyticsFixture()
        let job = try EarningsBasis(period: fixture.range(0, 30), netIncome: fixture.money("1200"), matchedHours: nil)
        let result = try FinancialEquivalentEngine.earning(
            context: fixture.context, current: fixture.context.basis,
            cost: fixture.money("2400"), earnings: [job])
        #expect(try result.value?.incomePeriods == fixture.rational("2"))
        #expect(result.value?.workHours == nil)
        #expect(!result.gaps.isEmpty)
    }

    @Test func savingPaceNeedsPositiveDenominatorAndRetainsItsPeriod() throws {
        let fixture = try AnalyticsFixture()
        let pace = try SavingPace(amount: fixture.money("300"), observedPeriod: fixture.range(0, 30))
        let result = try FinancialEquivalentEngine.saving(
            context: fixture.context, current: fixture.context.basis,
            need: fixture.money("1000"), pace: pace)
        #expect(
            try result.value?.periods == ExactRational(numerator: ExactDecimal("10"), denominator: ExactDecimal("3")))
        #expect(result.value?.pace == pace)
        let unavailable = try FinancialEquivalentEngine.saving(
            context: fixture.context, current: fixture.context.basis,
            need: fixture.money("1000"),
            pace: SavingPace(amount: fixture.money("0"), observedPeriod: fixture.range(0, 30)))
        #expect(unavailable.value == nil)
    }

    @Test func refundSurplusIsCreditAndPeriodsCannotBeInvented() throws {
        let fixture = try AnalyticsFixture()
        let credit = try FinancialEquivalentEngine.earning(
            context: fixture.context, current: fixture.context.basis,
            cost: fixture.money("-100"), earnings: [])
        #expect(try credit.value?.credit == fixture.money("100"))
        #expect(credit.value?.workHours == .zero)
        let jobs = try [
            EarningsBasis(period: fixture.range(0, 30), netIncome: fixture.money("100"), matchedHours: .one),
            EarningsBasis(period: fixture.range(31, 60), netIncome: fixture.money("100"), matchedHours: .one),
        ]
        let mismatched = try FinancialEquivalentEngine.earning(
            context: fixture.context, current: fixture.context.basis,
            cost: fixture.money("100"), earnings: jobs)
        #expect(mismatched.value == nil)
        #expect(mismatched.gaps == ["unmatched earnings periods"])
        let tooMany = try Array(repeating: #require(jobs.first), count: 4097)
        #expect(throws: DomainValidationError.self) {
            try FinancialEquivalentEngine.earning(
                context: fixture.context, current: fixture.context.basis,
                cost: fixture.money("100"), earnings: tooMany)
        }
    }

    @Test func savingEquivalentUsesExplicitExactForeignExchange() throws {
        let fixture = try AnalyticsFixture()
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("1.2"),
            provenance: RateProvenance(source: "selected", date: fixture.day))
        let context = try FinancialCalculationContext(
            basis: fixture.context.basis, cutoff: fixture.day,
            reportingCurrency: .usd, rates: [rate])
        let pace = try SavingPace(amount: Money("10", currency: .eur), observedPeriod: fixture.range(0, 30))
        let result = try FinancialEquivalentEngine.saving(
            context: context, current: context.basis,
            need: fixture.money("24"), pace: pace)
        #expect(try result.value?.periods == fixture.rational("2"))
    }

    @Test func aLossMakingOrZeroIncomeJobMakesTheEquivalentUnavailable() throws {
        let fixture = try AnalyticsFixture()
        let period = try fixture.range(0, 30)
        let profitable = try EarningsBasis(
            period: period, netIncome: fixture.money("600"), matchedHours: fixture.rational("150"))
        let loss = try EarningsBasis(
            period: period, netIncome: fixture.money("-600"), matchedHours: fixture.rational("150"))
        let zero = try EarningsBasis(
            period: period, netIncome: fixture.money("0"), matchedHours: fixture.rational("10"))
        let foreignLoss = try EarningsBasis(
            period: period, netIncome: Money("-50", currency: .eur), matchedHours: fixture.rational("10"))
        for jobs in [[profitable, loss], [profitable, zero], [profitable, foreignLoss]] {
            let result = try FinancialEquivalentEngine.earning(
                context: fixture.context, current: fixture.context.basis, cost: fixture.money("100"), earnings: jobs)
            #expect(result.value == nil)
            #expect(result.gaps == ["nonpositive job earnings"])
        }
    }

    @Test func aNegativeSavingNeedIsACreditNotAMissingPace() throws {
        let fixture = try AnalyticsFixture()
        let noPace = try SavingPace(amount: fixture.money("0"), observedPeriod: fixture.range(0, 30))
        let credit = try FinancialEquivalentEngine.saving(
            context: fixture.context, current: fixture.context.basis, need: fixture.money("-50"), pace: noPace)
        #expect(credit.value?.periods == .zero)
        #expect(try credit.value?.credit == fixture.money("50"))
        #expect(credit.gaps.isEmpty)
        let need = try FinancialEquivalentEngine.saving(
            context: fixture.context, current: fixture.context.basis, need: fixture.money("50"), pace: noPace)
        #expect(need.value == nil)
        #expect(need.gaps == ["positive saving pace"])
    }

    @Test func earningsInAnotherCurrencyNeedAnExplicitRate() throws {
        let fixture = try AnalyticsFixture()
        let job = try EarningsBasis(
            period: fixture.range(0, 30), netIncome: Money("120", currency: .eur), matchedHours: fixture.rational("10"))
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("1.2"),
            provenance: RateProvenance(source: "selected", date: fixture.day))
        let withRate = try FinancialCalculationContext(
            basis: fixture.context.basis, cutoff: fixture.day, reportingCurrency: .usd, rates: [rate])
        // 120 EUR at 1.2 is 144 USD for 10 hours, so a cost of 72 USD is half a period and 5 hours.
        let converted = try FinancialEquivalentEngine.earning(
            context: withRate, current: withRate.basis, cost: fixture.money("72"), earnings: [job])
        #expect(try converted.value?.incomePeriods == fixture.rational("0.5"))
        #expect(try converted.value?.workHours == fixture.rational("5"))
        let withoutRate = try FinancialEquivalentEngine.earning(
            context: fixture.context, current: fixture.context.basis, cost: fixture.money("72"), earnings: [job])
        #expect(withoutRate.value == nil)
        #expect(!withoutRate.gaps.isEmpty)
    }
}
