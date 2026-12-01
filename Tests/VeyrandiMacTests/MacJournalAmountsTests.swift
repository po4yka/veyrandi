import Foundation
import Testing
import VeyrandiCore

struct MacJournalAmountsTests {
    @Test func expensesKeepTheirFullComponentAmountAndOriginalCurrency() throws {
        let metadata = try RecordMetadata(spaceID: .init(), createdAt: Date())
        let components = try [
            EventComponent(metadata: metadata, purpose: .expense, amount: Money("100", currency: .eur)),
            EventComponent(metadata: metadata, purpose: .expense, amount: Money("3.25", currency: .usd)),
            EventComponent(metadata: metadata, purpose: .fee, amount: Money("1", currency: .eur)),
            EventComponent(metadata: metadata, purpose: .expense, amount: Money("2.75", currency: .usd)),
        ]
        let expected = try [Money("-100", currency: .eur), Money("-6", currency: .usd)]
        #expect(MacJournalAmounts.expenses(in: components) == expected)
    }
}
