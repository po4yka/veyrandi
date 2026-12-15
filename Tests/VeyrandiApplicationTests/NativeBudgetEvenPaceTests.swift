import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetEvenPaceTests {
    private func pace(
        spent: String, rentDay: Int = 5, dollarRent: Bool = false, excludeRent: Bool = false,
        direction: ObligationDirection = .payable
    ) throws -> NativeBudgetPace {
        let fixture = try NativeBudgetPaceFixture()
        let rules = excludeRent ? [BudgetSelection(accounts: [fixture.accountReference])] : []
        let plan = try fixture.plan(limit: dollarRent ? "120" : "400", rules: rules)
        let unit = dollarRent ? fixture.dollarUnit : fixture.unit
        let amount = try Money(dollarRent ? "50" : "100", currency: unit.currency)
        let today = try fixture.day(9, dollarRent ? 15 : 10)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.6"),
            provenance: .init(source: "Manual", date: today, observedAt: fixture.instant, manualOverride: true))
        let start = try fixture.day(9, 1)
        let terms = try RecurrenceTerms(
            metadata: fixture.metadata, effective: .init(start: start, end: start.adding(days: 365)),
            settings: .init(
                schedule: .monthly(every: 1, day: rentDay), clock: .init(timeZoneIdentifier: "Europe/Berlin")))
        let rule = try RecurrenceRule(
            metadata: fixture.metadata, name: "Rent", terms: [.init(spaceID: fixture.space, id: terms.id)])
        let rent = try RepeatingPaymentPlan(
            payment: .init(
                metadata: fixture.metadata, direction: direction, rule: .init(spaceID: fixture.space, id: rule.id)),
            rule: rule,
            terms: [
                .init(
                    recurrence: .init(terms: terms, anchor: start), amount: amount,
                    isEstimate: false, account: .init(spaceID: fixture.space, id: unit.id), category: nil,
                    note: nil)
            ])
        let base = try fixture.read(plan, [try fixture.expense(spent, 9, 2)])
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: base.ledger.accounts, units: base.ledger.units,
            openings: base.ledger.openings, events: base.ledger.events, catalog: base.ledger.catalog,
            planning: .init(budgets: [plan], repeatingPayments: [rent]))
        let read = try FinancialEngineRead(ledger: book, basis: base.basis.with(generation: book.generation))
        return try NativeBudgetPace.make(
            plan: plan, period: try fixture.period(plan, 9), read: read, today: today, rates: dollarRent ? [rate] : [])
    }

    @Test func aPlannedIncomeLeavesTheEvenPaceUnchanged() throws {
        let income = try #require(try pace(spent: "50", direction: .receivable).even)
        let withoutPlan = try #require(try pace(spent: "50", excludeRent: true).even)
        let rent = try #require(try pace(spent: "50").even)
        #expect(income.line == withoutPlan.line)
        #expect(income.line != rent.line)
    }

    @Test func onlySelectedConvertedRentMarksTheEvenPaceAndGap() throws {
        let mixed = try #require(try pace(spent: "50", rentDay: 20, dollarRent: true).even)
        #expect(mixed.amount?.money == (try Money("45", currency: .eur)))
        #expect(mixed.amount?.isEstimated == true)
        guard case .ahead(let gap) = mixed.status else {
            Issue.record("Expected an advance")
            return
        }
        #expect(gap.money == (try Money("5", currency: .eur)))
        #expect(gap.isEstimated)
        let local = try #require(try pace(spent: "50", rentDay: 20, dollarRent: true, excludeRent: true).even)
        #expect(local.amount?.money == (try Money("60", currency: .eur)))
        #expect(local.amount?.isEstimated == false)
        #expect(local.status == .onPace)
    }

    @Test func theRentCountsOnItsDayAndTheRestSpreadsByDay() throws {
        let even = try #require(try pace(spent: "200").even)
        #expect(even.amount?.money == (try Money("200.00", currency: .eur)))
        #expect(even.share == 0.5)
        #expect(even.line.count == 30)
        #expect(abs((even.line.first?.value ?? 0) - 10) < 1e-9, "1 September: 300 / 30.")
        #expect(abs((even.line[4].value) - 150) < 1e-9, "5 September: 50 spread and the rent.")
        #expect(abs((even.line.last?.value ?? 0) - 400) < 1e-9)
        #expect(even.status == .onPace)
    }

    @Test func spendingAboveThePaceIsAheadAndAboveTheLimitIsOver() throws {
        let ahead = try #require(try pace(spent: "260").even)
        #expect(ahead.status == .ahead(try #require(NativeBudgetFigure(eur("60")))))
        let over = try #require(try pace(spent: "450").even)
        #expect(over.status == .over)
    }

    @Test("Budget pace and calendar use the terms of the payment date")
    func termsChangeAfterPayment() throws {
        let fixture = try NativeBudgetPaceFixture()
        let food = try fixture.category("Food")
        let shopping = try fixture.category("Shopping")
        let budget = try fixture.plan(limit: "400", rules: [.init(categories: [food.reference])])
        let period = try fixture.period(budget, 9)
        let start = try fixture.day(9, 1)
        let earlier = try FinancialDateRange(start: start, end: fixture.day(9, 15))
        let later = try FinancialDateRange(start: fixture.day(9, 16), end: fixture.day(10, 31))
        let terms = try zip([earlier, later], [food.reference, shopping.reference]).map { dates, category in
            let recurrence = try RecurrenceTerms(
                metadata: fixture.metadata, effective: dates,
                settings: .init(
                    schedule: .monthly(every: 1, day: 5), clock: .init(timeZoneIdentifier: "Europe/Berlin")))
            return try RepeatingPaymentTerms(
                recurrence: .init(terms: recurrence, anchor: start), amount: Money("100", currency: .eur),
                isEstimate: false, account: .init(spaceID: fixture.space, id: fixture.unit.id),
                category: category, note: nil)
        }
        let rule = try RecurrenceRule(
            metadata: fixture.metadata, name: "Payment",
            terms: terms.map { .init(spaceID: fixture.space, id: $0.recurrence.terms.id) })
        let payment = try RepeatingPaymentPlan(
            payment: .init(
                metadata: fixture.metadata, direction: .payable, rule: .init(spaceID: fixture.space, id: rule.id)),
            rule: rule, terms: terms)
        let base = try fixture.read(budget, [], categories: [food.record, shopping.record])
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: base.ledger.accounts, units: base.ledger.units,
            openings: base.ledger.openings, catalog: base.ledger.catalog,
            planning: .init(budgets: [budget], repeatingPayments: [payment]))
        let read = try FinancialEngineRead(ledger: book, basis: base.basis)
        let today = try fixture.day(9, 10)
        let pace = try NativeBudgetPace.make(plan: budget, period: period, read: read, today: today)
        #expect(pace.even?.amount?.money == (try Money("200", currency: .eur)))
        let items = try NativePlannedCalendar.items(in: book, window: period.definition.dates, asOf: today)
        #expect(items.map(\.category) == ["Food"])
    }

    private func eur(_ text: String) throws -> ExactQuantity {
        ExactQuantity(value: ExactRational(try ExactDecimal(text)), unit: .money(.eur))
    }
}

private extension CalculationReadBasis {
    func with(generation: Revision) throws -> CalculationReadBasis {
        try .init(
            spaceID: spaceID, principal: principal, storeID: storeID, storeGeneration: generation,
            accessRevision: accessRevision)
    }
}
