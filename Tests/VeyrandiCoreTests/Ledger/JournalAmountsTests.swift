import Foundation
import Testing
import VeyrandiCore

struct JournalAmountsTests {
    private static let instant = Date(timeIntervalSince1970: 1_790_251_200)

    @Test func expensesKeepTheirFullComponentAmountAndOriginalCurrency() throws {
        let metadata = try RecordMetadata(spaceID: .init(), createdAt: Self.instant)
        let components = try [
            EventComponent(metadata: metadata, purpose: .expense, amount: Money("100", currency: .eur)),
            EventComponent(metadata: metadata, purpose: .expense, amount: Money("3.25", currency: .usd)),
            EventComponent(metadata: metadata, purpose: .fee, amount: Money("1", currency: .eur)),
            EventComponent(metadata: metadata, purpose: .expense, amount: Money("2.75", currency: .usd)),
        ]
        let expected = try [Money("-100", currency: .eur), Money("-6", currency: .usd)]
        #expect(JournalAmounts.expenses(in: components) == expected)
        #expect(JournalAmounts.expenses(in: [components[2]]).isEmpty)
    }

    @Test func theJournalListsOnlyExpensesWithAFinancialEffectNewestFirst() throws {
        let space = SpaceID()
        let account = try Account(
            metadata: RecordMetadata(spaceID: space, createdAt: Self.instant), name: "Bank", type: .bank)
        let unit = try AccountUnit(
            metadata: RecordMetadata(spaceID: space, createdAt: Self.instant),
            account: .init(spaceID: space, id: account.id), currency: .eur)
        func event(
            _ purpose: ComponentPurpose, day: Int, created: TimeInterval, state: LifecycleState = .active
        ) throws -> LedgerEvent {
            let createdAt = Self.instant.addingTimeInterval(created)
            let updatedAt = createdAt.addingTimeInterval(60)
            let record = try RecordMetadata(spaceID: space, createdAt: createdAt, updatedAt: updatedAt, state: state)
            let money = try Money("10", currency: .eur)
            let component = try EventComponent(metadata: record, purpose: purpose, amount: money)
            let movement = try AccountMovement(
                metadata: record, component: .init(spaceID: space, id: component.id), unit: unit,
                amount: money.negated())
            return try LedgerEvent(
                metadata: record,
                dates: .init(financialDate: .init(year: 2026, month: 9, day: day), recordedAt: createdAt),
                content: .init(components: [component], movements: [movement]))
        }
        let older = try event(.expense, day: 20, created: 0)
        let sameDayFirst = try event(.expense, day: 24, created: 0)
        let sameDayLater = try event(.expense, day: 24, created: 120)
        let fee = try event(.fee, day: 25, created: 0)
        let removal = LifecycleState.trashed(removedAt: Self.instant.addingTimeInterval(30))
        let trashed = try event(.expense, day: 26, created: 0, state: removal)
        let listed = JournalAmounts.expenseEvents(in: [older, fee, sameDayFirst, trashed, sameDayLater])
        #expect(listed.map(\.id) == [sameDayLater.id, sameDayFirst.id, older.id])
    }
}
