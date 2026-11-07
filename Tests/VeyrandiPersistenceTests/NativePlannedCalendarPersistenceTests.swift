import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// The Planned view and the agenda read what a reopened store holds, so these cases also prove relaunch.
struct NativePlannedCalendarPersistenceTests {
    private final class Harness {
        let fixture: NativeLedgerFixture
        let folder: URL
        let url: URL
        var repository: SwiftDataLedgerRepository
        var clock: Date

        init() async throws {
            fixture = try NativeLedgerFixture()
            folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            url = folder.appending(path: "planned.sqlite")
            repository = try SwiftDataLedgerRepository(
                storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
            clock = fixture.instant
            _ = try await repository.commit(
                fixture.setup(), expectedBasis: repository.read(spaceID: fixture.space).basis, at: clock)
        }
        deinit { try? FileManager.default.removeItem(at: folder) }

        func read() async throws -> FinancialEngineRead { try await repository.read(spaceID: fixture.space) }

        func relaunch() async throws -> FinancialEngineRead {
            repository = try SwiftDataLedgerRepository(
                storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
            return try await read()
        }

        func stamp() -> NativeOccurrenceStamp {
            clock = clock.addingTimeInterval(60)
            return .init(operationID: UUID(), deviceID: fixture.device, instant: clock)
        }

        func commit(_ prepared: NativeOccurrencePrepared) async throws {
            _ = try await repository.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: clock)
        }

        /// 100 EUR on the first of each month from 1 Oct 2026.
        func rule(
            named name: String = "Rent", category: ScopedReference<VeyrandiCore.Category>? = nil
        ) async throws -> EntityID<RepeatingPayment> {
            let input = try NativeRepeatingPaymentInput(
                spaceID: fixture.space, name: name, amount: Money("100", currency: .eur), isEstimate: false,
                account: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), category: category, note: nil,
                schedule: .monthly(every: 1, day: 1), missingDay: .lastValidDay,
                start: FinancialDate(year: 2026, month: 10, day: 1), timeZoneIdentifier: "UTC")
            try await commit(NativeOccurrenceCommands.save(input, read: try await read(), stamp: stamp()))
            return input.id
        }

        func category(_ name: String) async throws -> ScopedReference<VeyrandiCore.Category> {
            let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
            let category = try VeyrandiCore.Category(
                metadata: metadata, name: name, applicability: .expense,
                color: .housing)
            _ = try await repository.commit(
                fixture.command("category", [.category(category)]), expectedBasis: read().basis, at: clock)
            return .init(spaceID: fixture.space, id: category.id)
        }

        func subscription() async throws -> SubscriptionPlan {
            let plan = try NativeSubscriptionOwnerTests().annual(fixture)
            let read = try await read()
            let prepared = try NativeSubscriptionPreparation.prepare(
                .init(
                    proposed: plan, original: nil, operationID: UUID(), cutoff: fixture.day,
                    timeZoneIdentifier: "UTC"),
                read: read, deviceID: fixture.device, at: clock)
            _ = try await repository.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: clock)
            return plan
        }
    }

    private func day(_ month: Int, _ day: Int, year: Int = 2026) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    private func october() throws -> FinancialDateRange {
        try .init(start: try day(10, 1), end: try day(10, 31))
    }

    @Test func aPaymentRowRoutesToItsOccurrenceAndAChargeRowToItsSubscription() async throws {
        let harness = try await Harness()
        let rule = try await harness.rule()
        let plan = try await harness.subscription()
        let chargeDay = harness.fixture.day
        let read = try await harness.relaunch()
        let window = try FinancialDateRange(start: chargeDay, end: try day(11, 30))
        let items = try NativePlannedCalendar.items(in: read.ledger, window: window, asOf: chargeDay)
        #expect(
            items.first { $0.name == "Rent" }?.source == .payment(plan: rule, slot: try day(10, 1)))
        #expect(items.first { $0.name == "Annual service" }?.source == .subscription(plan.subscription.id))
    }

    @Test func paymentNamesItsCategoryAndEqualRowsKeepOneOrder() async throws {
        let harness = try await Harness()
        let housing = try await harness.category("Housing")
        let first = try await harness.rule(category: housing)
        let second = try await harness.rule()
        _ = try await harness.rule(named: "Bank")
        let read = try await harness.relaunch()
        let window = try FinancialDateRange(start: try day(10, 1), end: try day(10, 1))
        let items = try NativePlannedCalendar.items(in: read.ledger, window: window, asOf: try day(10, 1))
        #expect(items.map(\.name) == ["Bank", "Rent", "Rent"])
        let rents = items.filter { $0.name == "Rent" }
        #expect(rents[0].id < rents[1].id)
        let slot = try day(10, 1)
        #expect(items.first { $0.source == .payment(plan: first, slot: slot) }?.category == "Housing")
        #expect(items.first { $0.source == .payment(plan: second, slot: slot) }?.category == nil)
    }

    @Test func skippedPaymentLeavesAndPostponedPaymentMovesAfterRelaunch() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let start = try await harness.read()
        let window = try FinancialDateRange(start: try day(10, 1), end: try day(12, 31))
        let rows = try NativeOccurrenceAgenda.occurrences(in: start.ledger, window: window, asOf: try day(10, 1))
        try await harness.commit(
            NativeOccurrenceCommands.skip(rows[0], read: start, stamp: harness.stamp()))
        let skipped = try await harness.read()
        try await harness.commit(
            NativeOccurrenceCommands.postpone(rows[1], to: try day(11, 5), read: skipped, stamp: harness.stamp()))

        let read = try await harness.relaunch()
        let items = try NativePlannedCalendar.items(in: read.ledger, window: window, asOf: try day(10, 1))
        #expect(items.map(\.date) == [try day(11, 5), try day(12, 1)])
        #expect(items.first?.status == .postponed(from: try day(11, 1)))
    }

    @Test func approvedPaymentIsNoLongerPlanned() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let start = try await harness.read()
        let first = try #require(
            try NativeOccurrenceAgenda.occurrences(in: start.ledger, window: try october(), asOf: try day(10, 1)).first)
        try await harness.commit(NativeOccurrenceCommands.approve(first, read: start, stamp: harness.stamp()))
        let read = try await harness.relaunch()
        #expect(try NativePlannedCalendar.items(in: read.ledger, window: try october(), asOf: try day(10, 1)).isEmpty)
    }

    @Test func agendaCoversFourteenDaysFromTodayGroupedByDay() async throws {
        let harness = try await Harness()
        _ = try await harness.rule()
        let read = try await harness.relaunch()
        // 18 Sep to 1 Oct holds the first payment; 17 Sep does not reach it.
        let reached = try NativePlannedCalendar.agenda(in: read.ledger, today: try day(9, 18))
        #expect(reached.window == (try FinancialDateRange(start: try day(9, 18), end: try day(10, 1))))
        #expect(reached.groups.map(\.date) == [try day(10, 1)])
        #expect(reached.groups.first?.totals == [try Money("100", currency: .eur)])
        let short = try NativePlannedCalendar.agenda(in: read.ledger, today: try day(9, 17))
        #expect(short.groups.isEmpty)
    }
}
