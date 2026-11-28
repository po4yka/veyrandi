import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativePurchaseCheckForeignPriceTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func goalBook(_ goals: [(String, FinancialDate?)]) throws -> LedgerBook {
        var (book, _) = try fixture.book([])
        for (name, deadline) in goals {
            var input = NativeGoalInput(spaceID: fixture.space)
            input.name = name; input.currency = .eur; input.deadline = deadline
            let prepared = try NativeGoalPreparation.prepare(
                input, amount: fixture.money("300.00"), read: fixture.entry.read(book),
                deviceID: fixture.entry.device, at: fixture.entry.instant)
            book = try book.applying(prepared.command, at: fixture.entry.instant).book
        }
        return book
    }

    private func check(
        _ price: Money, _ book: LedgerBook, job: NativeJob? = nil
    ) throws -> NativePurchaseCheck {
        try NativePurchaseChecks.evaluate(
            .init(price: price, payJob: job), read: fixture.entry.read(book), rates: [], book: NativePurchaseBook(),
            today: fixture.day(10, 31), commitments: Date())
    }

    private func missingUSD() throws -> NativeCheckLine<NativeGoalDelay> {
        .unavailable(.missingRate(.init(sources: [.usd], target: .eur, asOf: try fixture.day(10, 31))))
    }

    @Test func theGoalWithTheEarliestDeadlineIsChosenThenTheNameBreaksTies() throws {
        let early = try fixture.day(11, 15)
        let late = try fixture.day(11, 29)
        let ordered = try goalBook([("Zeta", nil), ("Alpha", late), ("Beta", early)])
        guard case .value(let first) = try check(fixture.money("90.00"), ordered).goalDelay else {
            Issue.record("expected a goal delay")
            return
        }
        #expect(first.goal == "Beta")
        let tied = try goalBook([("Mike", late), ("Kilo", late)])
        guard case .value(let delay) = try check(fixture.money("90.00"), tied).goalDelay else {
            Issue.record("expected a goal delay")
            return
        }
        #expect(delay.goal == "Kilo")
        let undated = try goalBook([("Yak", nil), ("Axe", nil)])
        #expect(try check(fixture.money("90.00"), undated).goalDelay == .unavailable(.noSavingRate("Axe")))
    }

    @Test func aPriceWithoutARateGivesNoGoalDelayOrWorkHours() throws {
        let book = try goalBook([("Bike", fixture.day(11, 29))])
        let price = try Money("90.00", currency: .usd)
        let terms = NativeJobTerms(
            starts: try fixture.day(1, 1),
            definition: try PayDefinition(
                basis: .hourly(fixture.money("20.00")),
                adjustments: PayAdjustments(userDeductionRate: ExactDecimal("0.1"))))
        let job = NativeJob(name: "Studio", currency: .eur, terms: [terms], createdAt: fixture.entry.instant)
        let result = try check(price, book, job: job)
        #expect(result.goalDelay == (try missingUSD()))
        let gap = NativeMissingRate(sources: [.usd], target: .eur, asOf: try fixture.day(10, 31))
        #expect(result.workHours == .unavailable(.missingRate(gap)))
    }

    @Test func aPriceWithoutARateGivesNoSavingTime() throws {
        var rows: [NativePurchaseFixture.Row] = []
        for month in 7...9 {
            rows.append(
                .init(amount: "3000.00", day: try fixture.day(month, 1), category: fixture.salary, purpose: .income))
        }
        let (book, _) = try fixture.book(rows)
        let result = try check(Money("900.00", currency: .usd), book)
        let gap = NativeMissingRate(sources: [.eur], target: .usd, asOf: try fixture.day(10, 31))
        #expect(result.savingTime == .unavailable(.missingRate(gap)))
    }
}
