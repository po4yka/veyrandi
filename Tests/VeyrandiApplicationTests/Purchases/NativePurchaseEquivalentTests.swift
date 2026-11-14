import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native purchase check saving time and repeated cost")
struct NativePurchaseEquivalentTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func check(
        _ price: String, rows: [NativePurchaseFixture.Row], repeats: NativeRepeat? = nil
    ) throws -> NativePurchaseCheck {
        let (book, _) = try fixture.book(rows)
        return try NativePurchaseChecks.evaluate(
            .init(price: fixture.money(price), repeats: repeats), read: fixture.entry.read(book), rates: [],
            book: NativePurchaseBook(), today: fixture.day(10, 31), commitments: Date())
    }

    @Test("Saving time is the price over the average saving of the last 3 whole months: 900 / 600 is 1.5 months")
    func savingTime() throws {
        var rows: [NativePurchaseFixture.Row] = []
        for month in 7...9 {
            rows.append(
                .init(amount: "3000.00", day: try fixture.day(month, 1), category: fixture.salary, purpose: .income))
            rows.append(.init(amount: "2400.00", day: try fixture.day(month, 10), category: fixture.shopping))
        }
        // October is the current month and June is before the window: neither counts.
        rows.append(.init(amount: "5000.00", day: try fixture.day(10, 5), category: fixture.shopping))
        rows.append(.init(amount: "9000.00", day: try fixture.day(6, 5), category: fixture.salary, purpose: .income))
        let line = try check("900.00", rows: rows).savingTime
        let window = try FinancialDateRange(start: fixture.day(7, 1), end: fixture.day(9, 30))
        #expect(
            line
                == .value(.init(months: try ExactDecimal("1.5"), perMonth: try fixture.money("600.00"), period: window))
        )
    }

    @Test("No positive saving in the window gives no saving time, never zero months")
    func noSaving() throws {
        let rows: [NativePurchaseFixture.Row] = [
            .init(amount: "1000.00", day: try fixture.day(8, 1), category: fixture.salary, purpose: .income),
            .init(amount: "1200.00", day: try fixture.day(8, 3), category: fixture.shopping),
        ]
        #expect(try check("900.00", rows: rows).savingTime == .unavailable(.noSaving))
        #expect(try check("900.00", rows: []).savingTime == .unavailable(.noSaving))
    }

    @Test("Fees count as spending, as in the reports: 3000 income, 2900 spent, and 150 fees save nothing")
    func feesAreSpending() throws {
        var rows: [NativePurchaseFixture.Row] = []
        for month in 7...9 {
            rows.append(
                .init(amount: "3000.00", day: try fixture.day(month, 1), category: fixture.salary, purpose: .income))
            rows.append(.init(amount: "2900.00", day: try fixture.day(month, 10), category: fixture.shopping))
            rows.append(.init(amount: "150.00", day: try fixture.day(month, 12), purpose: .fee))
        }
        #expect(try check("900.00", rows: rows).savingTime == .unavailable(.noSaving))
    }

    @Test("A repeated cost adds up over 1, 5, and 10 years at a constant price")
    func repeatedCost() throws {
        let costs = try check("9.99", rows: [], repeats: .monthly).repeatedCosts
        #expect(costs.map(\.years) == [1, 5, 10])
        #expect(
            costs.map(\.total) == [
                try fixture.money("119.88"), try fixture.money("599.40"), try fixture.money("1198.80"),
            ])
        #expect(try check("9.99", rows: []).repeatedCosts.isEmpty)
    }
}
