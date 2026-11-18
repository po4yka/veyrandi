import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetCheckTests {
    /// The draft of the scenario budget: Groceries 250.00, Eating out 120.00, Transport 30.00.
    private func draft(_ fixture: NativeBudgetEnvelopeFixture) throws -> (NativeBudgetInput, NativeBudgetAmounts) {
        var input = NativeBudgetInput(
            spaceID: fixture.space, anchor: try fixture.day(9, 1), horizonEnd: try fixture.day(10, 31))
        input.name = "Household"; input.currency = .eur
        input.envelopes = [fixture.groceries, fixture.eatingOut, fixture.transport].map { .init(categoryID: $0.id) }
        let limits = try ["250", "120", "30"].map { try fixture.eur($0) }
        let amounts = NativeBudgetAmounts(
            limit: try fixture.eur("0"),
            envelopes: Dictionary(uniqueKeysWithValues: zip(input.envelopes.map(\.ruleID), limits)))
        return (input, amounts)
    }

    @Test func noIncomeBelowSpentAndUnbudgetedInOrder() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let read = try fixture.read(fixture.book([]))
        let (input, amounts) = try draft(fixture)
        let warnings = NativeBudgetCheck.warnings(
            input: input, amounts: amounts, read: read, rates: [], today: fixture.today)
        #expect(
            warnings.map(\.kind) == [
                .noIncome(limits: try fixture.eur("400")),
                .belowSpent(
                    rule: input.envelopes[1].ruleID, name: "Eating out", spent: try fixture.eur("168.40"),
                    limit: try fixture.eur("120")),
                .unbudgeted(count: 1, spent: try fixture.eur("12.50")),
            ])
        #expect(warnings.map(\.isInformation) == [false, false, true])
    }

    @Test func overIncomeAndOverCash() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let events = try fixture.spending() + [try fixture.event("350", fixture.salary, 9, 1, purpose: .income)]
        let read = try fixture.read(fixture.book([], events: events, opening: "0"))
        let (input, amounts) = try draft(fixture)
        let warnings = NativeBudgetCheck.warnings(
            input: input, amounts: amounts, read: read, rates: [], today: fixture.today)
        // Cash is 0.00 + 350.00 - 424.00, clamped at zero.
        #expect(
            Array(warnings.map(\.kind).prefix(2)) == [
                .overIncome(limits: try fixture.eur("400"), income: try fixture.eur("350")),
                .overCash(limits: try fixture.eur("400"), cash: try fixture.eur("0")),
            ])
    }

    @Test func aRateHistoryWithTwoDaysOfOnePairKeepsTheCashWarning() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let events = try fixture.spending() + [try fixture.event("350", fixture.salary, 9, 1, purpose: .income)]
        let read = try fixture.read(fixture.book([], events: events, opening: "0"))
        let (input, amounts) = try draft(fixture)
        let rates = try [1, 2].map { day in
            try ExchangeRateBasis(
                pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.92"),
                provenance: .init(source: "Manual", date: fixture.day(9, day), manualOverride: true))
        }
        let warnings = NativeBudgetCheck.warnings(
            input: input, amounts: amounts, read: read, rates: rates, today: fixture.today)
        #expect(warnings.map(\.kind).contains(.overCash(limits: try fixture.eur("400"), cash: try fixture.eur("0"))))
    }

    @Test func noWarningsWhenLimitsFitIncomeCashAndSpending() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let events = [
            try fixture.event("100", fixture.groceries, 9, 5),
            try fixture.event("2000", fixture.salary, 9, 1, purpose: .income),
        ]
        let read = try fixture.read(fixture.book([], events: events))
        let (input, amounts) = try draft(fixture)
        #expect(
            NativeBudgetCheck.warnings(input: input, amounts: amounts, read: read, rates: [], today: fixture.today)
                .isEmpty)
    }

    @Test func aSingleLimitHasNoEnvelopeWarningsAndAMissingCurrencyHasNone() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let read = try fixture.read(fixture.book([]))
        var input = NativeBudgetInput(
            spaceID: fixture.space, anchor: try fixture.day(9, 1), horizonEnd: try fixture.day(10, 31))
        input.name = "Household"
        let amounts = NativeBudgetAmounts(limit: try fixture.eur("400"))
        #expect(
            NativeBudgetCheck.warnings(input: input, amounts: amounts, read: read, rates: [], today: fixture.today)
                .isEmpty)
        input.currency = .eur
        #expect(
            NativeBudgetCheck.warnings(input: input, amounts: amounts, read: read, rates: [], today: fixture.today)
                .map(\.kind) == [.noIncome(limits: try fixture.eur("400"))])
        #expect(
            NativeBudgetCheck.warnings(input: input, amounts: nil, read: read, rates: [], today: fixture.today).isEmpty)
    }

    @Test func afterTheHorizonTheCheckUsesTheLastPeriodAndBeforeItNone() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let events = try fixture.spending() + [try fixture.event("130", fixture.eatingOut, 10, 5)]
        let read = try fixture.read(fixture.book([], events: events))
        let (input, amounts) = try draft(fixture)
        let late = NativeBudgetCheck.warnings(
            input: input, amounts: amounts, read: read, rates: [], today: try fixture.day(11, 15))
        #expect(
            late.map(\.kind) == [
                .noIncome(limits: try fixture.eur("400")),
                .belowSpent(
                    rule: input.envelopes[1].ruleID, name: "Eating out", spent: try fixture.eur("130"),
                    limit: try fixture.eur("120")),
            ])
        let early = NativeBudgetCheck.warnings(
            input: input, amounts: amounts, read: read, rates: [], today: try fixture.day(8, 15))
        #expect(!early.contains { if case .belowSpent = $0.kind { true } else { false } })
        #expect(!early.contains { $0.isInformation })
    }

    @Test func aMissingRateSkipsTheIncomeAndCashWarnings() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let read = try fixture.read(fixture.book([]))
        var input = NativeBudgetInput(
            spaceID: fixture.space, anchor: try fixture.day(9, 1), horizonEnd: try fixture.day(10, 31))
        input.name = "Household"; input.currency = .usd
        let warnings = NativeBudgetCheck.warnings(
            input: input, amounts: .init(limit: try Money("400", currency: .usd)), read: read, rates: [],
            today: fixture.today)
        #expect(warnings.isEmpty)
    }
}
