import Foundation
import SwiftUI
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeLifeReminderSessionTests {
    private func day(_ value: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: 9, day: value)
    }

    private func bookWithWarranty() throws -> NativeLifeBook {
        var item = NativeOwnedItem(name: "Kettle", createdAt: Date(timeIntervalSince1970: 1_792_000_000))
        item.warranty = .init(
            starts: try day(1), expires: try day(24), conditions: "Store terms", reminderDaysBefore: 14)
        return NativeLifeBook(ownedItems: [item])
    }

    @Test func permissionFollowsTheSchedulerAndDefaultsToGranted() async {
        let denied = ReminderSchedulerDouble(permission: false, accepts: true)
        let withScheduler = NativeLifeSession(store: ReminderStoreDouble(book: .empty), reminders: denied)
        #expect(!(await withScheduler.requestReminderPermission()))
        let without = NativeLifeSession(store: ReminderStoreDouble(book: .empty))
        #expect(await without.requestReminderPermission())
    }

    @Test func remindersAreReplacedOnceForTheSameRequests() async throws {
        let scheduler = ReminderSchedulerDouble(permission: true, accepts: true)
        let session = NativeLifeSession(store: ReminderStoreDouble(book: try bookWithWarranty()), reminders: scheduler)
        await session.rescheduleReminders(today: try day(1))
        #expect(await scheduler.replaced.isEmpty)
        await session.load()
        await session.rescheduleReminders(today: try day(1))
        await session.rescheduleReminders(today: try day(1))
        let calls = await scheduler.replaced
        #expect(calls.count == 1)
        #expect(calls.first?.map(\.day) == [try day(10)])
    }

    @Test func aRefusedReplacementIsTriedAgain() async throws {
        let scheduler = ReminderSchedulerDouble(permission: true, accepts: false)
        let session = NativeLifeSession(store: ReminderStoreDouble(book: try bookWithWarranty()), reminders: scheduler)
        await session.load()
        await session.rescheduleReminders(today: try day(1))
        await session.rescheduleReminders(today: try day(1))
        #expect(await scheduler.replaced.count == 2)
    }

    @Test func theSessionTravelsInTheEnvironment() {
        let session = NativeLifeSession(store: ReminderStoreDouble(book: .empty))
        var values = EnvironmentValues()
        #expect(values.nativeLifeSession == nil)
        values.nativeLifeSession = session
        #expect(values.nativeLifeSession === session)
        _ = Color.clear.nativeLife(session, own: session)
    }
}

private actor ReminderSchedulerDouble: NativeWarrantyReminderScheduler {
    private(set) var replaced: [[NativeWarrantyReminderRequest]] = []
    private let permission: Bool
    private let accepts: Bool
    init(permission: Bool, accepts: Bool) {
        self.permission = permission
        self.accepts = accepts
    }
    func replace(_ requests: [NativeWarrantyReminderRequest]) async -> Bool {
        replaced.append(requests)
        return accepts
    }
    func requestPermission() async -> Bool { permission }
}

private actor ReminderStoreDouble: NativeLifeBookStore {
    private let stored: NativeLifeBook
    init(book: NativeLifeBook) { stored = book }
    func read() throws -> NativeLifeBook { stored }
    func save(_ book: NativeLifeBook, expectedRevision: Int) throws -> NativeLifeBook { book }
}
