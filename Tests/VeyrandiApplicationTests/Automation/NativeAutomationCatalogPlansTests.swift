import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAutomationCatalogPlansTests {
    @Test func budgetsAndNewestRecordsAreListedWithTheirCategoryNames() throws {
        let fixture = try NativeBudgetPaceFixture()
        let groceries = try fixture.category("Groceries")
        let plan = try fixture.plan(limit: "400")
        let events = try [
            fixture.record("10", unit: fixture.unit, category: groceries, 9, 5),
            fixture.record("20", unit: fixture.unit, category: groceries, 9, 12),
        ]
        let read = try fixture.read(plan, events, categories: [groceries.record]), today = try fixture.day(9, 24)
        let catalog = NativeAutomationCatalog.make(
            book: read.ledger, spaceName: "Synthetic book", today: today, upcoming: [],
            amountsHidden: false)
        #expect(catalog.items.filter { $0.kind == .budget }.map(\.name) == ["Food"])
        let records = catalog.find(.init(kind: .record)).items
        #expect(records.map(\.date) == (try [fixture.day(9, 12), fixture.day(9, 5)]))
        #expect(records.map(\.name) == ["Groceries", "Groceries"])
    }

    @Test func goalsAndSubscriptionsAreListedByName() throws {
        let fixture = try NativeSubscriptionPlanFixture()
        let target = try FundingTarget(
            metadata: fixture.metadata, name: "Trip",
            definition: .init(purpose: .goal, target: fixture.money("1000.00")))
        let goal = try SavingsGoal(
            metadata: fixture.metadata, target: .init(spaceID: fixture.space, id: target.id))
        let music = try fixture.steady("Music", .monthly(every: 1, day: 28), "9.99", through: fixture.day(2027, 12, 31))
        let book = try LedgerBook(
            spaceID: fixture.space, planning: .init(targets: [target], goals: [goal], subscriptions: [music]))
        let catalog = NativeAutomationCatalog.make(
            book: book, spaceName: "Synthetic book", today: fixture.today, upcoming: [], amountsHidden: false)
        #expect(catalog.find(.init(kind: .goal)).items.map(\.name) == ["Trip"])
        #expect(catalog.find(.init(kind: .service)).items.map(\.name) == ["Music"])
    }
}
