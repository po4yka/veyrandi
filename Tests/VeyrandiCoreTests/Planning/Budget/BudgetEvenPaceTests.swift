import Foundation
import Testing

@testable import VeyrandiCore

/// Owner decision 2026-11-09: each planned payment counts in full on its due day, and the rest of the limit
/// spreads evenly by calendar day. Every value is exact.
struct BudgetEvenPaceTests {
    private func eur(_ text: String) throws -> ExactQuantity {
        ExactQuantity(value: ExactRational(try ExactDecimal(text)), unit: .money(.eur))
    }
    private func day(_ value: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: 9, day: value) }
    private var september: FinancialDateRange {
        get throws { try FinancialDateRange(start: day(1), end: day(30)) }
    }
    private func charges() throws -> [BudgetPlannedCharge] {
        [.init(day: try day(5), amount: try eur("100")), .init(day: try day(20), amount: try eur("50"))]
    }

    @Test func plannedPaymentsCountOnTheirDayAndTheRestSpreadsByDay() throws {
        let pace = try BudgetEvenPace(capacity: eur("400"), period: september, planned: charges())
        // 100 due by the 10th, and 250 × 10 / 30 spread: 550/3.
        let tenth = try pace.amount(on: day(10))
        #expect(tenth.value == (try ExactRational(numerator: ExactDecimal("550"), denominator: ExactDecimal("3"))))
        let fourth = try pace.amount(on: day(4)).value
        #expect(
            fourth == (try ExactRational(numerator: ExactDecimal("100"), denominator: ExactDecimal("3"))),
            "Before the first payment only the spread counts: 250 × 4 / 30.")
        #expect(try pace.amount(on: day(30)) == eur("400"), "The line ends at the limit.")
        #expect(try pace.amount(on: FinancialDate(year: 2026, month: 8, day: 31)) == eur("0"))
        #expect(try pace.amount(on: FinancialDate(year: 2026, month: 10, day: 1)) == eur("400"))
        #expect(try pace.line().count == 30)
        #expect(try pace.line().last == eur("400"))
    }

    @Test func aheadIsAnyAmountAboveThePaceWhileTheLimitIsNotReached() throws {
        let pace = try BudgetEvenPace(capacity: eur("400"), period: september, planned: charges())
        let today = try day(10)
        let ahead = try pace.status(spent: eur("200"), on: today)
        let fifty = ExactQuantity(
            value: try ExactRational(numerator: ExactDecimal("50"), denominator: ExactDecimal("3")), unit: .money(.eur))
        #expect(ahead == .ahead(fifty), "200 − 550/3 = 50/3.")
        #expect(try pace.status(spent: eur("150"), on: today) == .onPace)
        #expect(try pace.status(spent: eur("400"), on: today) == .onPace, "At the limit is not over and not ahead.")
        #expect(try pace.status(spent: eur("400.01"), on: today) == .over)
    }

    @Test func plannedPaymentsAboveTheLimitLeaveNothingToSpread() throws {
        let pace = try BudgetEvenPace(
            capacity: eur("100"), period: september, planned: [.init(day: try day(5), amount: try eur("150"))])
        #expect(try pace.amount(on: day(4)) == eur("0"))
        #expect(try pace.amount(on: day(10)) == eur("150"))
    }

    @Test func aChargeOutsideThePeriodOrInAnotherCurrencyIsRefused() throws {
        #expect(throws: DomainValidationError.self) {
            try BudgetEvenPace(
                capacity: eur("400"), period: september,
                planned: [.init(day: try FinancialDate(year: 2026, month: 10, day: 2), amount: try eur("10"))])
        }
        let dollars = ExactQuantity(value: ExactRational(try ExactDecimal("10")), unit: .money(.usd))
        #expect(throws: DomainValidationError.self) {
            try BudgetEvenPace(
                capacity: eur("400"), period: september, planned: [.init(day: try day(3), amount: dollars)])
        }
    }

    @Test func theBudgetRulesSelectThePlannedPaymentsAndConvertThem() throws {
        let fixture = try BudgetEnvelopeFixture()
        let plan = try fixture.plan(
            rules: [fixture.envelope(fixture.groceries, "250"), fixture.envelope(fixture.transport, "30", rank: 1)],
            limit: "280")
        let book = try fixture.book(plan)
        let period = try #require(plan.periods.first).definition.dates
        let basis = try CalculationReadBasis(
            spaceID: fixture.space, principal: .init(), storeID: UUID(), storeGeneration: book.generation,
            accessRevision: .init(spaceID: fixture.space, generation: .initial))
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Manual", date: fixture.day, observedAt: fixture.instant, manualOverride: true))
        let context = try FinancialCalculationContext(
            basis: basis, cutoff: fixture.day, reportingCurrency: .eur, rates: [rate])
        func payment(
            _ category: VeyrandiCore.Category, _ amount: Money, day: Int = 2
        ) throws -> BudgetPlannedPayment {
            .init(
                day: try fixture.day.adding(days: day), amount: amount,
                category: .init(spaceID: fixture.space, id: category.id), account: nil)
        }
        let selected = try BudgetEvenPace.charges(
            [
                payment(fixture.groceries, fixture.money("40")), payment(fixture.eatingOut, fixture.money("15")),
                payment(fixture.transport, fixture.money("10", .usd)),
                payment(fixture.groceries, fixture.money("99"), day: 60),
            ], plan: plan, period: period, ledger: book, context: context)
        #expect(selected.gaps.isEmpty)
        #expect(
            selected.charges.map(\.amount) == [try eur("40"), try eur("5")], "Eating out has no rule; 10 USD is 5 EUR.")
        let unrated = try BudgetEvenPace.charges(
            [payment(fixture.transport, fixture.money("10", .gel))], plan: plan, period: period, ledger: book,
            context: context)
        #expect(!unrated.gaps.isEmpty, "A payment without a rate leaves the pace unknown.")
        #expect(unrated.charges.isEmpty, "A payment without a rate adds no charge.")
    }

    @Test func aOneDayPeriodHasTheWholePaceOnItsDay() throws {
        let pace = try BudgetEvenPace(
            capacity: eur("30"), period: FinancialDateRange(start: day(7), end: day(7)), planned: [])
        #expect(try pace.amount(on: day(7)) == eur("30"))
        #expect(try pace.status(spent: eur("0"), on: day(7)) == .onPace)
    }

    @Test func aNegativePlannedChargeIsRefused() throws {
        #expect(throws: DomainValidationError.self) {
            try BudgetEvenPace(
                capacity: eur("400"), period: september, planned: [.init(day: try day(3), amount: eur("-50"))])
        }
    }

    @Test func anExcludingRuleOfALowerRankWins() throws {
        let fixture = try BudgetEnvelopeFixture()
        let groceries = try fixture.envelope(fixture.groceries, nil)
        let excluded = try BudgetRule(
            metadata: fixture.metadata, budget: fixture.reference, rank: -1,
            selection: .init(categories: [.init(spaceID: fixture.space, id: fixture.groceries.id)], excluded: true))
        let plan = try fixture.plan(rules: [groceries, excluded], limit: "250")
        let book = try fixture.book(plan)
        let period = try #require(plan.periods.first).definition.dates
        let basis = try CalculationReadBasis(
            spaceID: fixture.space, principal: .init(), storeID: UUID(), storeGeneration: book.generation,
            accessRevision: .init(spaceID: fixture.space, generation: .initial))
        let context = try FinancialCalculationContext(basis: basis, cutoff: fixture.day, reportingCurrency: .eur)
        let payment = BudgetPlannedPayment(
            day: try fixture.day.adding(days: 1), amount: try fixture.money("40"),
            category: .init(spaceID: fixture.space, id: fixture.groceries.id), account: nil)
        let result = try BudgetEvenPace.charges(
            [payment], plan: plan, period: period, ledger: book, context: context)
        #expect(result.charges.isEmpty && result.gaps.isEmpty, "The excluding rule of a lower rank wins.")
    }
}
