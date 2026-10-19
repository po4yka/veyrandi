import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// The share of the planned average month in the recorded spending and income of the month of today. Today is 24
/// September 2026. The average month is EUR 36.89, which is a plan of 442.68 over 12 months.
struct NativeSubscriptionMonthShareTests {
    private let september: FinancialDate

    init() throws {
        september = try FinancialDate(year: 2026, month: 9, day: 1)
    }

    private func quantity(_ amount: String, _ currency: Currency = .eur) throws -> ExactQuantity {
        MoneyCalculations.quantity(try Money(amount, currency: currency))
    }

    @Test func theAverageMonthIsAWholePercentOfTheSpendingAndOfTheIncome() throws {
        let share = try #require(
            try NativeSubscriptionMonthShare.make(
                averageMonth: quantity("36.89"), spending: quantity("1378.22"), income: quantity("3410.00"),
                month: september))
        #expect(share.rows.map(\.base) == [.spending, .income])
        // 36.89 / 1378.22 = 0.02677, which is 2.68 percent and shows as 3; 36.89 / 3410.00 = 0.01082 shows as 1.
        #expect(share.rows.map(\.percent.canonicalString) == ["3", "1"])
        let spending = try ExactRational(numerator: ExactDecimal("36.89"), denominator: ExactDecimal("1378.22"))
        #expect(try share.rows[0].ratio.compared(to: spending) == .orderedSame)
        #expect(share.rows[0].total == (try quantity("1378.22")))
        #expect(share.rows[1].total == (try quantity("3410.00")))
        #expect(share.month == september)
        #expect(share.rows.allSatisfy { !$0.totalIsEstimated })
    }

    @Test func aZeroOrUnavailableBaseRemovesItsRow() throws {
        let zeroIncome = try #require(
            try NativeSubscriptionMonthShare.make(
                averageMonth: quantity("36.89"), spending: quantity("1378.22"), income: quantity("0"), month: september)
        )
        #expect(zeroIncome.rows.map(\.base) == [.spending])
        let noSpending = try #require(
            try NativeSubscriptionMonthShare.make(
                averageMonth: quantity("36.89"), spending: nil, income: quantity("3410.00"), month: september))
        #expect(noSpending.rows.map(\.base) == [.income])
        #expect(
            try NativeSubscriptionMonthShare.make(
                averageMonth: quantity("36.89"), spending: quantity("0"), income: nil, month: september) == nil)
    }

    @Test func aBaseInAnotherCurrencyAndANegativeBaseHaveNoRow() throws {
        #expect(
            try NativeSubscriptionMonthShare.make(
                averageMonth: quantity("36.89"), spending: quantity("1378.22", .usd), income: quantity("-5.00"),
                month: september) == nil)
    }

    @Test func halfAPercentRoundsToTheEvenWholePercent() throws {
        // 2.50 / 100.00 is 2.5 percent, which rounds to 2; 3.50 / 100.00 is 3.5 percent, which rounds to 4.
        let low = try #require(
            try NativeSubscriptionMonthShare.make(
                averageMonth: quantity("2.50"), spending: quantity("100.00"), income: nil, month: september))
        let high = try #require(
            try NativeSubscriptionMonthShare.make(
                averageMonth: quantity("3.50"), spending: quantity("100.00"), income: nil, month: september))
        #expect(low.rows.first?.percent.canonicalString == "2")
        #expect(high.rows.first?.percent.canonicalString == "4")
    }

    @Test func aConvertedBaseIsMarkedAsAnEstimate() throws {
        let share = try #require(
            try NativeSubscriptionMonthShare.make(
                averageMonth: quantity("36.89"), spending: quantity("1378.22"), income: nil, month: september,
                baseIsEstimated: true))
        #expect(share.rows.allSatisfy { $0.totalIsEstimated })
    }
}

/// The report of the month of today: a book with EUR income and expenses in September 2026. Today is 24 September, so
/// an expense on 28 September and an expense in August are outside the report.
struct NativeSubscriptionMonthShareReportTests {
    private let space = SpaceID()
    private let instant = Date(timeIntervalSince1970: 1_790_208_000)
    private let metadata: RecordMetadata
    private let unit: AccountUnit
    private let dollarUnit: AccountUnit
    private let accounts: [Account]

    init() throws {
        metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let bank = try Account(metadata: metadata, name: "Bank", type: .bank)
        let dollars = try Account(metadata: metadata, name: "Dollars", type: .bank)
        accounts = [bank, dollars]
        unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: space, id: bank.id), currency: .eur)
        dollarUnit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: space, id: dollars.id), currency: .usd)
    }

    private func day(_ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: month, day: day)
    }

    private func event(
        _ amount: String, _ month: Int, _ day: Int, income: Bool = false, in unit: AccountUnit? = nil
    ) throws -> LedgerEvent {
        let target = unit ?? self.unit
        let money = try Money(amount, currency: target.currency)
        let component = try EventComponent(
            metadata: metadata, purpose: income ? .income : .expense, amount: money)
        let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: target, amount: income ? money : money.negated())
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: self.day(month, day), recordedAt: instant),
            content: .init(components: [component], movements: [movement]))
    }

    private func read(_ events: [LedgerEvent]) throws -> FinancialEngineRead {
        let openings = [
            try AccountOpening(metadata: metadata, unit: unit, amount: Money("5000", currency: .eur), date: day(8, 1)),
            try AccountOpening(
                metadata: metadata, unit: dollarUnit, amount: Money("1000", currency: .usd), date: day(8, 1)),
        ]
        let book = try LedgerBook(
            spaceID: space, accounts: accounts, units: [unit, dollarUnit], openings: openings, events: events)
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: space, principal: EntityID<LocalIdentity>(), storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: space, generation: .initial)))
    }

    private func average() throws -> ExactQuantity {
        MoneyCalculations.quantity(try Money("36.89", currency: .eur))
    }

    @Test func theReportOfTheMonthThroughTodayGivesTheTwoBases() throws {
        let events = [
            try event("3410.00", 9, 1, income: true), try event("1000.00", 9, 2), try event("378.22", 9, 20),
            try event("1000.00", 9, 28), try event("500.00", 8, 15),
        ]
        let share = try #require(
            try NativeSubscriptionMonthShare.calculate(
                read: read(events), today: day(9, 24), currency: .eur, rates: [], averageMonth: average()))
        // Spending is 1000.00 + 378.22 = 1378.22 and income is 3410.00; the expense on the 28th is after today.
        #expect(share.month == (try day(9, 1)))
        #expect(share.rows.map(\.base) == [.spending, .income])
        #expect(share.rows[0].total == MoneyCalculations.quantity(try Money("1378.22", currency: .eur)))
        #expect(share.rows[1].total == MoneyCalculations.quantity(try Money("3410.00", currency: .eur)))
        #expect(share.rows.map(\.percent.canonicalString) == ["3", "1"])
        #expect(share.rows.allSatisfy { !$0.totalIsEstimated })
    }

    @Test func aMonthWithoutIncomeHasOnlyTheSpendingRow() throws {
        let share = try #require(
            try NativeSubscriptionMonthShare.calculate(
                read: read([event("1378.22", 9, 2)]), today: day(9, 24), currency: .eur, rates: [],
                averageMonth: average()))
        #expect(share.rows.map(\.base) == [.spending])
    }

    @Test func aMonthWithoutRecordsHasNoShare() throws {
        let share = try NativeSubscriptionMonthShare.calculate(
            read: read([event("500.00", 8, 15)]), today: day(9, 24), currency: .eur, rates: [],
            averageMonth: average())
        #expect(share == nil)
    }

    @Test func anExpenseWithoutARateMakesTheReportIncompleteAndRemovesTheShares() throws {
        let events = [try event("3410.00", 9, 1, income: true), try event("20.00", 9, 10, in: dollarUnit)]
        let share = try NativeSubscriptionMonthShare.calculate(
            read: read(events), today: day(9, 24), currency: .eur, rates: [], averageMonth: average())
        #expect(share == nil)
    }
}
