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

    @Test func anOverviewPaymentHasTheMarkOfTheSamePlannedPayment() throws {
        let fixture = try NativeRecordFixture()
        let rent = try VeyrandiCore.Category(metadata: fixture.metadata, name: "Rent", icon: .house, color: .housing)
        var book = try catalogBook(fixture, [.category(rent)])
        let plans: [(String, VeyrandiCore.Category?)] = [("Rent", rent), ("Loose", nil)]
        for (name, category) in plans {
            let input = try NativeRepeatingPaymentInput(
                spaceID: fixture.space, name: name, amount: Money("40", currency: .eur), isEstimate: false,
                account: .init(spaceID: fixture.space, id: fixture.base.sourceUnit.id),
                category: category.map(fixture.reference), note: nil,
                schedule: .monthly(every: 1, day: fixture.day.day),
                missingDay: .lastValidDay, start: fixture.day, timeZoneIdentifier: "UTC")
            let stamp = NativeOccurrenceStamp(operationID: UUID(), deviceID: fixture.device, instant: fixture.later)
            let command = try NativeOccurrenceCommands.save(input, read: fixture.base.read(book), stamp: stamp).command
            book = try book.applying(command, at: fixture.later).book
        }
        let overview = try NativeOverviewProjection.calculate(
            read: fixture.base.read(book), query: overviewQuery(day: fixture.day, instant: fixture.later)
        ).upcoming
        let planning = try NativePlannedCalendar.agenda(in: book, today: fixture.day).groups.flatMap(\.items)
        let marks = Dictionary(uniqueKeysWithValues: overview.map { ($0.title, $0.identity) })
        #expect(marks == ["Rent": .category(rent.id, .house, .housing), "Loose": .uncategorized])
        #expect(marks == Dictionary(uniqueKeysWithValues: planning.map { ($0.name, $0.identity) }))
    }
}
