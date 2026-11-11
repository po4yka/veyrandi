import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// A trip plans its budget by category and reads the spending of its linked records in each category.
@Suite("Trip plan by category")
struct NativeTripCategoryPlanTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    func trip(
        plan: [NativeTripCategoryBudget], events: Set<UUID> = []
    ) throws -> NativeOverviewTrip {
        try NativeOverviewTrip(
            definition: .init(
                name: "Lisbon", kind: .trip,
                dates: .init(start: try fixture.day(9, 26), end: try fixture.day(9, 28)),
                budget: try fixture.money("300.00")),
            linkedEventIDs: events, extras: .init(categoryPlan: plan))
    }

    @Test("Food 100 with 25 spent leaves 75; spending outside the plan is Other")
    func spentPerCategory() throws {
        let day = try fixture.day(9, 26)
        let (book, events) = try fixture.book([
            .init(amount: "20.00", day: day, category: fixture.eatingOut),
            .init(amount: "5.00", day: day, category: fixture.eatingOut),
            .init(amount: "40.00", day: day, category: fixture.shopping),
            .init(amount: "9.00", day: day, category: fixture.eatingOut),
        ])
        let linked = Set(events.prefix(3).map(\.rawValue))
        let trip = try trip(
            plan: [.init(category: fixture.eatingOut.id, planned: try fixture.money("100.00"))], events: linked)
        let read = try NativeTripCategorySpending.read(
            trip: trip, read: try fixture.entry.read(book), today: try fixture.day(10, 1))
        #expect(read.rows.count == 1)
        #expect(read.rows[0].category == fixture.eatingOut.id)
        #expect(read.rows[0].spent == (try fixture.money("25.00")))
        #expect(read.rows[0].remaining == (try fixture.money("75.00")))
        #expect(read.other == (try fixture.money("40.00")))
        #expect(read.planned == (try fixture.money("100.00")))
    }

    @Test("A category is planned once, in the trip budget currency, at entry precision")
    func planRules() throws {
        let food = fixture.eatingOut.id
        #expect(throws: DomainValidationError.self) {
            _ = try trip(plan: [
                .init(category: food, planned: try fixture.money("10")),
                .init(category: food, planned: try fixture.money("20")),
            ])
        }
        #expect(throws: DomainValidationError.self) {
            _ = try trip(plan: [.init(category: food, planned: try Money("10", currency: .usd))])
        }
        #expect(throws: DomainValidationError.self) {
            _ = try NativeTripCategoryBudget(category: food, planned: try fixture.money("-1"))
        }
        #expect(throws: DomainValidationError.self) {
            _ = try NativeTripCategoryBudget(category: food, planned: try fixture.money("1.005"))
        }
    }

    @Test("Changing links keeps the category plan")
    func linksKeepPlan() throws {
        let plan = [try NativeTripCategoryBudget(category: fixture.eatingOut.id, planned: try fixture.money("50"))]
        let changed = try trip(plan: plan).with(linkedEventIDs: [UUID()], isClosed: true)
        #expect(changed.extras.categoryPlan == plan)
    }
}
