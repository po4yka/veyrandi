import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeFinancialReportTests {
    @Test func acceptedExpenseAndIncomeHaveExactFlowAndSourceRows() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        for (kind, amount) in [(NativeEntryKind.expense, "12.50"), (.income, "100.25")] {
            var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, kind: kind)
            draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
            let prepared = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money(amount, currency: .eur)), read: fixture.read(book),
                deviceID: fixture.device, instant: fixture.instant)
            book = try book.applying(prepared.command, at: fixture.instant).book
        }
        let read = try read(book)
        let result = try NativeFinancialReport.calculate(
            read: read, query: .init(period: .init(start: fixture.day, end: fixture.day)),
            cutoff: fixture.day, reportingCurrency: .eur)
        let report = try #require(result.value)
        #expect(result.gaps.isEmpty)
        #expect(report.flowTotalsComplete)
        let income = try ExactRational(ExactDecimal("100.25"))
        let spending = try ExactRational(ExactDecimal("12.50"))
        let savings = try ExactRational(ExactDecimal("87.75"))
        #expect(report.totals.income.value == income)
        #expect(report.totals.netSpending.value == spending)
        #expect(report.totals.savings.value == savings)
        #expect(Set(try report.drillDown.map(\.event.id)) == Set(book.events.map(\.id)))
        #expect(result.context.basis == read.basis)
    }

    @Test func missingConversionRetainsOriginalRowsWithoutInventedTotal() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let event = try fixture.transfer()
        book = try book.applying(fixture.command("report-transfer", [.event(event)]), at: fixture.instant).book
        let result = try NativeFinancialReport.calculate(
            read: read(book), query: .init(period: .init(start: fixture.day, end: fixture.day)),
            cutoff: fixture.day, reportingCurrency: .usd)
        let report = try #require(result.value)
        #expect(!report.flowTotalsComplete)
        #expect(result.gaps.contains("report-rate:EUR"))
        #expect(report.rows.allSatisfy { $0.original.currency == .eur && $0.value == nil })
        #expect(Set(try report.drillDown.map(\.event.id)) == [event.id])
    }

    private func read(_ book: LedgerBook) throws -> FinancialEngineRead {
        let owner = try LocalIdentity(displayName: "Synthetic report owner")
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }

    @Test func explicitRateProducesExactConvertedFlowAndRetainsRateEvidence() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("100.25", currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant)
        book = try book.applying(prepared.command, at: fixture.instant).book
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.25"),
            provenance: .init(source: "Manual", date: fixture.day, observedAt: fixture.instant, manualOverride: true))
        let result = try NativeFinancialReport.calculate(
            read: read(book), query: .init(period: .init(start: fixture.day, end: fixture.day)),
            cutoff: fixture.day, reportingCurrency: .usd, rates: [rate])
        let report = try #require(result.value)
        let expected = try ExactRational(ExactDecimal("125.3125"))
        let original = try Money("100.25", currency: .eur)
        #expect(result.gaps.isEmpty)
        #expect(report.totals.netSpending.value == expected)
        #expect(report.rows.first?.original == original)
        #expect(result.context.rates == [rate])
    }
}
