import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native Wallet tap reply")
struct NativeWalletReplyTests {
    private func budget(_ remaining: SystemSurfaceAmount?) throws -> SystemSurfaceBudget {
        let period = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 11, day: 1), end: FinancialDate(year: 2026, month: 11, day: 30))
        return SystemSurfaceBudget(
            budgetID: UUID(), name: "Main", period: period, daysLeft: 19, limit: nil, spent: nil,
            remaining: remaining, isOver: nil, cumulative: [])
    }

    @Test("The reply names what the budget has left after the payment: 120.00 - 4.50 is 115.50")
    func left() throws {
        let payment = try Money("4.50", currency: .eur)
        #expect(
            try NativeWalletReply.left(after: payment, in: budget(.init(Money("120.00", currency: .eur))))
                == (try Money("115.50", currency: .eur)))
        // Another currency or an estimated remaining amount names no budget.
        #expect(try NativeWalletReply.left(after: payment, in: budget(.init(Money("120.00", currency: .usd)))) == nil)
        #expect(
            try NativeWalletReply.left(
                after: payment, in: budget(.init(Money("120.00", currency: .eur), isEstimated: true)))
                == nil)
        #expect(try NativeWalletReply.left(after: payment, in: budget(nil)) == nil)
    }

    @Test("The allowance preview divides what the budget has left: (620.00 − 42.80) ÷ 10 days is 57.72 a day")
    func allowance() throws {
        // Today is 22 Oct in a period of 1–31 Oct: 10 days remain, today included.
        let period = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 10, day: 1), end: FinancialDate(year: 2026, month: 10, day: 31))
        func budget(_ remaining: String) throws -> SystemSurfaceBudget {
            SystemSurfaceBudget(
                budgetID: UUID(), name: "Main", period: period, daysLeft: 9, limit: nil, spent: nil,
                remaining: .init(try Money(remaining, currency: .eur)), isOver: nil, cumulative: [])
        }
        let payment = try Money("42.80", currency: .eur)
        let today = try FinancialDate(year: 2026, month: 10, day: 22)
        #expect(
            try NativeWalletReply.allowance(after: payment, in: budget("620.00"), today: today)
                == (try Money("57.72", currency: .eur)))
        // 100.00 − 42.80 = 57.20 left, and 57.20 ÷ 10 = 5.72 a day.
        #expect(
            try NativeWalletReply.left(after: payment, in: budget("100.00")) == (try Money("57.20", currency: .eur)))
        #expect(
            try NativeWalletReply.allowance(after: payment, in: budget("100.00"), today: today)
                == (try Money("5.72", currency: .eur)))
        // A payment over the budget leaves nothing for a day; it is never a negative allowance.
        #expect(
            try NativeWalletReply.allowance(after: payment, in: budget("40.00"), today: today)
                == (try Money("0.00", currency: .eur)))
        // After the period there is no allowance, and a budget in another currency names none.
        let later = try FinancialDate(year: 2026, month: 11, day: 1)
        #expect(try NativeWalletReply.allowance(after: payment, in: budget("620.00"), today: later) == nil)
        #expect(
            try NativeWalletReply.allowance(
                after: Money("42.80", currency: .usd), in: budget("620.00"), today: today) == nil)
    }

    @Test("An event with no positive amount has no payment and no price: the amount is not available and is never 0")
    func amountNotAvailable() throws {
        #expect(NativePurchaseSnippet.amount(nil, currency: "EUR") == nil)
        #expect(NativePurchaseSnippet.amount("0", currency: "EUR") == nil)
        #expect(NativePurchaseSnippet.amount("-42.80", currency: "EUR") == nil)
        #expect(NativePurchaseSnippet.amount("42.80", currency: nil) == nil)
        #expect(NativePurchaseSnippet.amount("42.80", currency: "??") == nil)
        #expect(NativePurchaseSnippet.amount("42.80", currency: "EUR") == (try Money("42.80", currency: .eur)))
    }
}
