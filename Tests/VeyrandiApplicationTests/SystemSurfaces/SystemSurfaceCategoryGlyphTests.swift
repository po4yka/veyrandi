import Foundation
import Testing
@testable import VeyrandiApplication
import VeyrandiCore

struct SystemSurfaceCategoryGlyphTests {
    private func category(icon: CategoryIcon?, id: Bool = true) throws -> NativeOverviewCategory {
        NativeOverviewCategory(
            categoryID: id ? EntityID(UUID()) : nil, isOther: false, name: id ? "Transport" : nil,
            amount: ExactQuantity(value: ExactRational(try ExactDecimal("12.50")), unit: .money(.eur)), share: nil,
            percent: nil,
            compactPercent: nil, eventIDs: [], complete: true, isEstimated: false, icon: icon, color: nil)
    }

    @Test func aCategoryCarriesItsStoredGlyph() throws {
        let row = SystemSurfaceCashFlow.Category(try category(icon: .bus), amount: nil)
        #expect(row.icon == "bus")
    }

    @Test func uncategorizedHasNoGlyph() throws {
        let row = SystemSurfaceCashFlow.Category(try category(icon: nil, id: false), amount: nil)
        #expect(row.icon == nil)
    }

    @Test func anUpcomingRowCarriesItsCategoryAndItsServiceUntilNamesAreMasked() throws {
        let fixture = try SystemSurfaceFixture()
        let home = try stored("Home", icon: .house, in: fixture)
        let sport = try stored("Sport", icon: .dumbbell, in: fixture)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.pace.account], units: [fixture.pace.unit],
            events: [try rent(home, in: fixture)], catalog: .init(categories: [home, sport]),
            planning: .init(subscriptions: [
                try subscription("Films", day: 27, category: sport, service: "netflix", in: fixture),
                try subscription("Gym", day: 28, category: sport, in: fixture),
                try subscription("Music", day: 29, category: nil, in: fixture),
            ]))
        let input = try SystemSurfaceSnapshotBuilder.Input(
            read: NativeSubscriptionPlanFixture(space: fixture.space).read(book), spaceName: "Home",
            currency: .init(reportingCurrency: .eur, facts: []), overview: nil, today: fixture.today,
            firstWeekday: 2, timeZone: .gmt, now: fixture.now, localeIdentifier: "en", amountsHidden: true,
            appLocked: false)
        let snapshot = SystemSurfaceSnapshotBuilder.snapshot(input)
        let items = try #require(snapshot.spaces.first?.upcoming.items)
        #expect(items.map(\.title) == ["Films", "Gym", "Music", "Rent"])
        #expect(items.map(\.icon) == ["dumbbell", "dumbbell", nil, "house"])
        #expect(items.map(\.service) == ["netflix", nil, nil, nil])
        let masked = try #require(snapshot.widgetSpaces.first?.upcoming.items)
        #expect(masked.map(\.icon) == [nil, nil, nil, nil])
        #expect(masked.map(\.service) == [nil, nil, nil, nil])
    }

    private func stored(
        _ name: String, icon: CategoryIcon, in fixture: SystemSurfaceFixture
    ) throws -> VeyrandiCore.Category {
        try .init(metadata: fixture.pace.metadata, name: name, icon: icon, color: .housing)
    }

    private func rent(_ category: VeyrandiCore.Category, in fixture: SystemSurfaceFixture) throws -> LedgerEvent {
        let plain = try fixture.event("25", 9, 30, note: "Rent")
        let component = try #require(plain.components.first)
        let split = try ClassificationSplit(
            metadata: fixture.pace.metadata, component: .init(spaceID: fixture.space, id: component.id),
            amount: component.amount, category: .init(spaceID: fixture.space, id: category.id))
        return try LedgerEvent(
            metadata: plain.metadata, dates: plain.dates,
            content: .init(
                components: plain.components, movements: plain.movements, classifications: [split],
                annotations: .init(note: "Rent")))
    }

    private func subscription(
        _ name: String, day: Int, category: VeyrandiCore.Category?, service: String? = nil,
        in fixture: SystemSurfaceFixture
    ) throws -> SubscriptionPlan {
        let plans = try NativeSubscriptionPlanFixture(space: fixture.space)
        let plan = try plans.steady(name, .monthly(every: 1, day: day), "9.99", through: plans.day(2027, 9, 23))
        let source = plan.subscription
        return try SubscriptionPlan(
            subscription: Subscription(
                id: source.id, metadata: source.metadata, name: source.name, recurrence: source.recurrence,
                profile: .init(
                    service: service, category: category.map { .init(spaceID: fixture.space, id: $0.id) })),
            rule: plan.rule, recurrences: plan.recurrences, terms: plan.terms, access: plan.access,
            reportingCurrency: plan.reportingCurrency, horizon: plan.horizon)
    }
}
