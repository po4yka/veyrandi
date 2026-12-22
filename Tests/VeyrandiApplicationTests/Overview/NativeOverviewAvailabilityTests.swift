import Testing
@testable import VeyrandiApplication
import VeyrandiCore

struct NativeOverviewAvailabilityTests {
    private let overflow = String(repeating: "9", count: 38)

    @Test func parsedMoneyAndDecimalAreNilForInvalidText() throws {
        #expect(Money.ifValid("12.50", currency: .eur) == (try Money("12.50", currency: .eur)))
        #expect(Money.ifValid("twelve", currency: .eur) == nil)
        #expect(ExactDecimal.ifValid("3.5") == (try ExactDecimal("3.5")))
        #expect(ExactDecimal.ifValid("three") == nil)
    }

    private func category(_ amount: ExactQuantity, name: String) -> NativeOverviewCategory {
        NativeOverviewCategory(
            categoryID: nil, isOther: false, name: name, amount: amount, share: nil, percent: nil,
            compactPercent: nil, eventIDs: [], complete: true, isEstimated: false)
    }

    private func quantity(_ text: String, _ currency: Currency = .eur) throws -> ExactQuantity {
        ExactQuantity(value: ExactRational(try ExactDecimal(text)), unit: .money(currency))
    }

    @Test func chartCategoriesGroupTheTailOrAreNilWhenTheTailCannotBeAdded() throws {
        let names = ["A", "B", "C", "D", "E", "F"]
        let same = try names.map { category(try quantity("10"), name: $0) }
        let grouped = try #require(NativeOverviewProjection.chartCategoriesIfAvailable(same))
        #expect(grouped.count == 5)
        #expect(grouped.last?.isOther == true)
        #expect(grouped.last?.amount == (try quantity("20")))
        var mixed = same
        mixed[5] = category(try quantity("10", .usd), name: "F")
        #expect(NativeOverviewProjection.chartCategoriesIfAvailable(mixed) == nil)
    }

    private func upcoming(_ id: String, _ amount: Money?) throws -> NativeOverviewUpcoming {
        NativeOverviewUpcoming(
            id: id, date: try FinancialDate(year: 2026, month: 9, day: 24), title: id, amount: amount,
            kind: .planned, subscriptionID: nil, eventID: nil, recordPurpose: nil, isEstimated: false,
            identity: .uncategorized)
    }

    @Test func upcomingTotalsSumByCurrencyOrAreNilWhenTheSumOverflows() throws {
        let items = try [
            upcoming("a", Money("5", currency: .eur)), upcoming("b", Money("7", currency: .eur)),
        ]
        let totals = try #require(NativeOverviewProjection.upcomingTotalsIfAvailable(items))
        #expect(totals == [try Money("12", currency: .eur)])
        let large = try Money(overflow, currency: .eur)
        let broken = try [upcoming("a", large), upcoming("b", large)]
        #expect(NativeOverviewProjection.upcomingTotalsIfAvailable(broken) == nil)
    }

    @Test func runwayCoversTheAgendaDaysOrIsNilAtTheLastDate() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space)
        let days = try #require(NativePlannedCalendar.runwayIfAvailable(in: book, today: fixture.day))
        #expect(days.count == NativePlannedCalendar.agendaDays)
        #expect(days.first?.date == fixture.day)
        let last = try FinancialDate(year: 9999, month: 12, day: 31)
        #expect(NativePlannedCalendar.runwayIfAvailable(in: book, today: last) == nil)
    }

    @Test func nextDebtPaymentIsTheEarliestStepOrNilWhenTheDatesRunOut() throws {
        var scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        let loan = try scenario.debt("Loan", principal: "1000", minimum: "250")
        let plans = try [scenario.plan(loan)]
        let read = try scenario.read
        let step = try #require(
            NativeDebtPaymentTimeline.nextIfAvailable(of: plans, read: read, cutoff: scenario.fixture.day))
        #expect(step.amount == (try scenario.eur("250")))
        let last = try FinancialDate(year: 9999, month: 12, day: 31)
        #expect(NativeDebtPaymentTimeline.nextIfAvailable(of: plans, read: read, cutoff: last) == nil)
    }
}
