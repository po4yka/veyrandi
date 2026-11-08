import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntityIdentityTests {
    private func catalogBook(
        _ fixture: NativeRecordFixture, _ catalog: [LedgerCommandOperation]
    ) throws -> LedgerBook {
        try LedgerBook(spaceID: fixture.space)
            .applying(fixture.base.setup(), at: fixture.base.instant).book
            .applying(fixture.base.command("catalog", catalog), at: fixture.base.instant).book
    }

    @Test func aRecordUsesTheStoredIconOfItsCategory() throws {
        let fixture = try NativeRecordFixture()
        let bus = try VeyrandiCore.Category(metadata: fixture.metadata, name: "Bus", icon: .bus, color: .housing)
        let event = try fixture.event(.expense, "5", category: bus)
        let book = try catalogBook(fixture, [.category(bus)])
        #expect(NativeEntityIdentity.record(event, in: book) == .category(bus.id, .bus, .housing))
    }

    @Test func aRecordWithNoCategoryNamesItsKind() throws {
        let fixture = try NativeRecordFixture()
        let book = try catalogBook(fixture, [.category(fixture.food)])
        #expect(NativeEntityIdentity.record(try fixture.event(.expense, "5"), in: book) == .uncategorized)
        #expect(NativeEntityIdentity.record(try fixture.event(.income, "5"), in: book) == .income)
        #expect(NativeEntityIdentity.record(try fixture.base.transfer(), in: book) == .transfer)
    }

    @Test func anArchivedOrUnknownCategoryStillShowsAMark() throws {
        let fixture = try NativeRecordFixture()
        let unknown = try VeyrandiCore.Category(metadata: fixture.metadata, name: "Gone", icon: .plane, color: .housing)
        let event = try fixture.event(.expense, "5", category: unknown)
        let book = try catalogBook(fixture, [.category(fixture.food)])
        #expect(NativeEntityIdentity.record(event, in: book) == .uncategorized)
    }

    @Test func aSubscriptionChargeWithoutAStoredCategoryClaimsNone() throws {
        let item = NativePlannedItem(
            source: .subscription(.init()), name: "Service", date: try .init(year: 2026, month: 10, day: 1),
            amount: nil, isEstimate: false, status: nil)
        #expect(item.identity == .subscription(nil))
    }

    @Test func aPlannedPaymentKeepsTheCategoryOfItsRule() throws {
        let id = EntityID<VeyrandiCore.Category>()
        let item = NativePlannedItem(
            source: .payment(plan: .init(), slot: try .init(year: 2026, month: 10, day: 1)), name: "Rent",
            date: try .init(year: 2026, month: 10, day: 1), amount: nil, isEstimate: false, status: nil,
            category: "Home", identity: .category(id, .house, .housing))
        #expect(item.identity == .category(id, .house, .housing))
    }
}
