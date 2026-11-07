import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// A synthetic book: income 100.25 on 24 Sep 2026; expenses 12.50 Groceries (24 Sep), 30 Transport (25 Sep),
/// 7.50 Groceries (28 Sep), all in EUR.
struct NativeStoryFixture {
    let base: NativeEntryFixture
    let book: LedgerBook

    private struct Entry {
        let kind: NativeEntryKind
        let day: Int
        let amount: String
        let category: VeyrandiCore.Category?
    }

    init() throws {
        base = try NativeEntryFixture()
        let groceries = try VeyrandiCore.Category(metadata: base.source.metadata, name: "Groceries", color: .housing)
        let transport = try VeyrandiCore.Category(metadata: base.source.metadata, name: "Transport", color: .housing)
        var current = try LedgerBook(spaceID: base.space).applying(base.setup(), at: base.instant).book
        let categories = try base.command("categories", [.category(groceries), .category(transport)])
        current = try current.applying(categories, at: base.instant).book
        let entries = [
            Entry(kind: .income, day: 24, amount: "100.25", category: nil),
            Entry(kind: .expense, day: 24, amount: "12.50", category: groceries),
            Entry(kind: .expense, day: 25, amount: "30", category: transport),
            Entry(kind: .expense, day: 28, amount: "7.50", category: groceries),
        ]
        for entry in entries {
            var draft = NativeEntryDraft(
                spaceID: base.space, date: try FinancialDate(year: 2026, month: 9, day: entry.day), kind: entry.kind)
            draft.source = .init(spaceID: base.space, id: base.sourceUnit.id)
            let space = base.space
            draft.category = entry.category.map { .init(spaceID: space, id: $0.id) }
            let prepared = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money(entry.amount, currency: .eur)), read: base.read(current),
                deviceID: base.device, instant: base.instant)
            current = try current.applying(prepared.command, at: base.instant).book
        }
        self.book = current
    }

    func report(from start: Int, to end: Int, today: FinancialDate) throws -> FinancialReport {
        let period = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 9, day: start), end: FinancialDate(year: 2026, month: 9, day: end))
        let result = try NativeFinancialReport.calculate(
            read: base.read(book), query: .init(period: period), cutoff: today, reportingCurrency: .eur)
        return try #require(result.value)
    }
}
