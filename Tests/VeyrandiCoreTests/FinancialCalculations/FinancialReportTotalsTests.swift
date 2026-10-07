import Foundation
import Testing
import VeyrandiCore

/// Worked example: 1 to 10 October 2026, all days elapsed. Income 1000 on day 1; expenses 300 on day 2
/// (merchant "Shop") and 100 on day 5; refund 50 on day 6.
/// Net spending is 400 - 50 = 350, savings 1000 - 350 = 650, savings rate 650 / 1000 = 0.65,
/// average daily spending 350 / 10 = 35, cash in 1050, cash out 400, net cash 650.
@Suite struct FinancialReportTotalsTests {
    private struct Example {
        let base: FinancialEngineFixture
        let shop: Counterparty
        let source: FinancialLedgerRead

        init(cutoffDay: Int = 9) throws {
            base = try FinancialEngineFixture()
            shop = try Counterparty(metadata: base.metadata, name: "Shop")
            let events = [
                try Self.flow(base, .income, "1000", day: 0, signedBy: 1),
                try Self.flow(base, .expense, "300", day: 1, signedBy: -1, counterparty: shop),
                try Self.flow(base, .expense, "100", day: 4, signedBy: -1),
                try Self.flow(base, .refund, "50", day: 5, signedBy: 1),
            ]
            let ledger = try LedgerBook(
                spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
                openings: [base.opening], events: events, catalog: .init(counterparties: [shop]))
            let context = try FinancialCalculationContext(
                basis: base.basis, cutoff: base.day.adding(days: cutoffDay), reportingCurrency: .usd)
            source = try FinancialLedgerRead(context: context, ledger: ledger)
        }

        private static func flow(
            _ base: FinancialEngineFixture, _ purpose: ComponentPurpose, _ amount: String, day: Int, signedBy sign: Int,
            counterparty: Counterparty? = nil
        ) throws -> LedgerEvent {
            let money = try Money(amount, currency: .usd)
            let component = try EventComponent(
                metadata: base.metadata, purpose: purpose, amount: money,
                counterparty: counterparty.map { .init(spaceID: base.metadata.spaceID, id: $0.id) })
            let movement = try AccountMovement(
                metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
                unit: base.unit, amount: sign < 0 ? money.negated() : money)
            return try LedgerEvent(
                metadata: base.metadata,
                dates: DateRoles(financialDate: base.day.adding(days: day), recordedAt: base.metadata.createdAt),
                content: .init(components: [component], movements: [movement]))
        }

        func report() throws -> FinancialReport {
            let result = try FinancialReportEngine.calculate(
                .init(
                    source: source,
                    query: .init(period: .init(start: base.day, end: base.day.adding(days: 9)))),
                currentReadBasis: base.basis)
            return try #require(result.value)
        }
    }

    private func decimal(_ text: String) throws -> ExactRational { try ExactRational(ExactDecimal(text)) }

    @Test func totalsFollowTheWorkedExample() throws {
        let totals = try Example().report().totals
        #expect(totals.income.value == (try decimal("1000")))
        #expect(totals.expenses.value == (try decimal("400")))
        #expect(totals.refunds.value == (try decimal("50")))
        #expect(totals.netSpending.value == (try decimal("350")))
        #expect(totals.savings.value == (try decimal("650")))
        #expect(totals.savingsRate == (try decimal("0.65")))
        #expect(totals.averageDailySpending?.value == (try decimal("35")))
        #expect(totals.cashInflow.value == (try decimal("1050")))
        #expect(totals.cashOutflow.value == (try decimal("400")))
        #expect(totals.netCashFlow.value == (try decimal("650")))
    }

    @Test func groupingsAddUpToTheWorkedExample() throws {
        let example = try Example()
        let report = try example.report()
        let days = Dictionary(
            uniqueKeysWithValues: try report.grouped(by: .day).map { ($0.key, $0) })
        #expect(days.count == 4)
        #expect(try days[.day(example.base.day)]?.income.value == decimal("1000"))
        #expect(try days[.day(example.base.day.adding(days: 1))]?.expenses.value == decimal("300"))
        #expect(try days[.day(example.base.day.adding(days: 4))]?.expenses.value == decimal("100"))
        #expect(try days[.day(example.base.day.adding(days: 5))]?.refunds.value == decimal("50"))

        let shopReference = ScopedReference<Counterparty>(spaceID: example.base.metadata.spaceID, id: example.shop.id)
        let counterparties = Dictionary(
            uniqueKeysWithValues: try report.grouped(by: .counterparty).map { ($0.key, $0) })
        #expect(counterparties.count == 2)
        #expect(try counterparties[.counterparty(shopReference)]?.netSpending.value == decimal("300"))
        #expect(try counterparties[.counterparty(nil)]?.netSpending.value == decimal("50"))
        #expect(try counterparties[.counterparty(nil)]?.income.value == decimal("1000"))

        let purposes = Dictionary(uniqueKeysWithValues: try report.grouped(by: .purpose).map { ($0.key, $0) })
        #expect(purposes.count == 3)
        #expect(try purposes[.purpose(.income)]?.income.value == decimal("1000"))
        #expect(try purposes[.purpose(.expense)]?.expenses.value == decimal("400"))
        #expect(try purposes[.purpose(.refund)]?.refunds.value == decimal("50"))

        let currencies = try report.grouped(by: .currency)
        #expect(currencies.map(\.key) == [.currency(.usd)])
        #expect(try currencies.first?.netSpending.value == decimal("350"))
        #expect(try currencies.first?.netCashFlow.value == decimal("650"))
    }

    @Test func spendingOf100ThenOf120ChangesByTwentyOrTwentyPercent() throws {
        let base = try FinancialEngineFixture()
        let next = try base.day.adding(days: 1)
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [base.expense("100"), base.expense("120", on: next)])
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: next, reportingCurrency: .usd)
        let source = try FinancialLedgerRead(context: context, ledger: ledger)
        let old = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: .init(start: base.day, end: base.day))),
            currentReadBasis: base.basis)
        let current = try FinancialReportEngine.calculate(
            .init(source: source, query: .init(period: .init(start: next, end: next))), currentReadBasis: base.basis)
        let result = try FinancialReportEngine.compare(previous: old, current: current, currentReadBasis: base.basis)
        #expect(result.value?.change.value == (try decimal("20")))
        #expect(result.value?.relativeChange == (try decimal("0.2")))
    }

    private func averageDailySpending(
        cutoff cutoffDay: Int, periodDays: Int = 30
    ) throws -> ExactQuantity? {
        let base = try FinancialEngineFixture()
        let ledger = try LedgerBook(
            spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
            openings: [base.opening], events: [base.expense("100")])
        let context = try FinancialCalculationContext(
            basis: base.basis, cutoff: base.day.adding(days: cutoffDay), reportingCurrency: .usd)
        let result = try FinancialReportEngine.calculate(
            .init(
                source: try .init(context: context, ledger: ledger),
                query: .init(period: try .init(start: base.day, end: base.day.adding(days: periodDays)))),
            currentReadBasis: base.basis)
        let totals = try #require(result.value).totals
        let average: ExactQuantity? = totals.averageDailySpending
        return average
    }

    @Test func anInProgressPeriodAveragesOverTheElapsedDays() throws {
        // 1 to 31 October, cutoff 10 October: 10 elapsed days, spending 100, so 10 per day.
        #expect(try averageDailySpending(cutoff: 9)?.value == (try decimal("10")))
    }

    @Test func aFullyElapsedPeriodAveragesOverItsWholeLength() throws {
        // 31 days, spending 100: 100 / 31.
        let expected = try decimal("100").divided(by: decimal("31"))
        #expect(try averageDailySpending(cutoff: 40)?.value == expected)
    }

    @Test func aPeriodThatHasNotStartedHasNoAverage() throws {
        #expect(try averageDailySpending(cutoff: -1) == nil)
    }
}
