import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeDebtInterestTests {
    @Test func interestBearingDebtKeepsItsTermsAndAccruesExactly() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(book)
        let fees = try Money("5", currency: .eur)
        let pause = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 12, day: 1), end: FinancialDate(year: 2027, month: 1, day: 31))
        var input = NativeDebtInput(spaceID: book.spaceID, opened: fixture.day)
        input.name = "Bank loan"; input.currency = .eur; input.direction = .owed
        input.policy = .init(dayCount: .actual360, accrual: .datedTerms, initialFees: fees)
        input.annualRate = try ExactDecimal("0.12")
        input.repayment = try .init(minimum: Money("100", currency: .eur), priority: 3, pause: pause)
        let prepared = try NativeDebtPreparation.prepare(
            input, principal: Money("1000", currency: .eur), read: read, deviceID: fixture.device, at: fixture.instant)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        let plan = try #require(accepted.capital.debts.first)
        #expect(plan.policy == input.policy)
        #expect(plan.repayment == input.repayment)
        #expect(plan.terms.map(\.annualRate) == [try ExactDecimal("0.12")])
        #expect(plan.terms[0].effective.start == fixture.day)
        #expect(accepted.events == book.events)
        let cutoff = try fixture.day.adding(days: 30)
        let basis = try fixture.read(accepted).basis
        let position = try #require(
            try DebtEngine.evaluate(
                plan.calculation(events: accepted.events),
                context: .init(basis: basis, cutoff: cutoff, reportingCurrency: .eur), currentBasis: basis
            ).value)
        #expect(position.interest == MoneyCalculations.quantity(try Money("10", currency: .eur)))
        #expect(position.fees == MoneyCalculations.quantity(fees))
    }

    @Test func aDatedDebtWithoutARateIsIncomplete() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var input = NativeDebtInput(spaceID: book.spaceID, opened: fixture.day)
        input.name = "Bank loan"; input.currency = .eur; input.direction = .owed
        input.policy = .init(accrual: .datedTerms)
        #expect(throws: DomainValidationError.invalidValue("debt annual rate")) {
            try NativeDebtPreparation.prepare(
                input, principal: Money("1000", currency: .eur), read: fixture.read(book), deviceID: fixture.device,
                at: fixture.instant)
        }
    }

    @Test func repaymentTermsRejectAnInvalidPriorityOrMinimum() throws {
        #expect(throws: DomainValidationError.outOfRange("debt priority")) {
            try DebtRepaymentTerms(priority: -1)
        }
        #expect(throws: DomainValidationError.self) {
            try DebtRepaymentTerms(minimum: Money("-1", currency: .eur))
        }
    }

    @Test func editingKeepsARateHistoryAndRewritesASingleRate() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var input = NativeDebtInput(spaceID: book.spaceID, opened: fixture.day)
        input.name = "Bank loan"; input.currency = .eur; input.direction = .owed
        input.policy = .init(accrual: .datedTerms); input.annualRate = try ExactDecimal("0.12")
        let first = try NativeDebtPreparation.prepare(
            input, principal: Money("1000", currency: .eur), read: fixture.read(book), deviceID: fixture.device,
            at: fixture.instant)
        let saved = try book.applying(first.command, at: fixture.instant).book
        var edit = try NativeDebtInput(editing: try #require(saved.capital.debts.first))
        #expect(edit.annualRate == (try ExactDecimal("0.12")))
        edit.annualRate = try ExactDecimal("0.10")
        let second = try NativeDebtPreparation.prepare(
            edit, principal: Money("1000", currency: .eur), read: fixture.read(saved), deviceID: fixture.device,
            at: fixture.instant.addingTimeInterval(60))
        let terms = second.source.terms
        #expect(terms.count == 1)
        #expect(terms[0].id == first.source.terms[0].id)
        #expect(terms[0].annualRate == (try ExactDecimal("0.10")))
    }

    @Test func percentEntryIsAnExactAnnualFraction() throws {
        #expect(try NativeDebtRateInput.parse("12,5", localeIdentifier: "ru_RU") == (try ExactDecimal("0.125")))
        #expect(try NativeDebtRateInput.parse("0", localeIdentifier: "en_US") == .zero)
        #expect(throws: DomainValidationError.self) {
            try NativeDebtRateInput.parse("-1", localeIdentifier: "en_US")
        }
        #expect(NativeDebtRateInput.percentText(try ExactDecimal("0.125"), localeIdentifier: "ru_RU") == "12,5")
    }
}
