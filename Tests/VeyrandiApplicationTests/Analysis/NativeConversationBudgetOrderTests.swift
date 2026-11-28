import Foundation
import Testing
@testable import VeyrandiApplication
import VeyrandiCore

struct NativeConversationBudgetOrderTests {
    @Test func budgetsWithTheSameNameAreSentInIdentifierOrderWithSequentialLabels() throws {
        let fixture = try NativeBudgetPaceFixture()
        let first = try fixture.plan(limit: "400"), second = try fixture.plan(limit: "250")
        let read = try fixture.read(first, [fixture.expense("20", 9, 3)], others: [second])
        let budgets = NativeConversationDomainSource.budgets(read: read, cutoff: try fixture.day(9, 24))
        #expect(budgets.map(\.id) == ["b1", "b2"])
        let expected = [first, second].map(\.budget.id.rawValue.uuidString).sorted()
        #expect(budgets.map(\.budget.id.rawValue.uuidString) == expected)
    }
}
