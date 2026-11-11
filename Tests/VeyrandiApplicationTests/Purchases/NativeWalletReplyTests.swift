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
}
