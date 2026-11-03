import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

/// Yields until the condition holds; fails the test with a clear message after a fixed number of turns.
@MainActor
private func waitUntil(_ what: String, _ condition: () async -> Bool) async -> Bool {
    for _ in 0..<100_000 {
        if await condition() { return true }
        await Task.yield()
    }
    Issue.record("Timed out waiting for \(what)")
    return false
}

/// The session over the real notification service, with a controlled preference store and notification center.
@MainActor
@Suite(.timeLimit(.minutes(1)))
struct NativeNotificationSessionBehaviorTests {
    @Test("Apply saves the next revision and schedules the exact reminder")
    func applySchedulesReminder() async throws {
        let store = SessionNotificationStore(value: try .fresh())
        let center = SessionNotificationCenter(authorization: .authorized)
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        await session.load()
        #expect(session.status?.schedule == .off)
        let time = try ReminderTimeOfDay(hour: 21, minute: 30)
        #expect(await session.apply(enabled: true, time: time, zone: "Asia/Tbilisi", language: .russian))
        let expected = try NativeDailyLoggingSchedule(time: time, timeZoneID: "Asia/Tbilisi", language: .russian)
        #expect(session.status?.preferences.revision == Revision(1))
        #expect(session.status?.preferences.timeZoneID == "Asia/Tbilisi")
        #expect(session.status?.schedule == .pending(expected))
        #expect(await center.pending == expected)
        #expect(!session.failed && !session.busy)
    }

    @Test("Apply before the first read, or with an unknown zone, saves nothing")
    func applyRefusals() async throws {
        let store = SessionNotificationStore(value: try .fresh())
        let center = SessionNotificationCenter(authorization: .authorized)
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        let time = try ReminderTimeOfDay(hour: 8, minute: 0)
        #expect(!(await session.apply(enabled: true, time: time, zone: "UTC", language: .english)))
        #expect(session.status == nil && !session.failed)
        await session.load()
        let loaded = session.status
        #expect(!(await session.apply(enabled: true, time: time, zone: "Not/AZone", language: .english)))
        #expect(session.failed)
        #expect(session.status == loaded)
        #expect(await store.saves == 0)
        #expect(await center.pending == nil)
    }

    @Test("A rejected save keeps the accepted status and reports the failure")
    func applySaveFailure() async throws {
        let store = SessionNotificationStore(value: try .fresh())
        let center = SessionNotificationCenter(authorization: .authorized)
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        await session.load()
        let loaded = session.status
        await store.setFailure(save: true)
        let time = try ReminderTimeOfDay(hour: 7, minute: 15)
        #expect(!(await session.apply(enabled: true, time: time, zone: "UTC", language: .english)))
        #expect(session.failed)
        #expect(session.status == loaded)
        #expect(await center.pending == nil)
    }

    @Test("Permission asks the center once and then schedules the enabled reminder")
    func requestPermissionSchedules() async throws {
        let time = try ReminderTimeOfDay(hour: 20, minute: 0)
        let enabled = try NativeNotificationPreferences(dailyLoggingEnabled: true, time: time, timeZoneID: "UTC")
        let store = SessionNotificationStore(value: enabled)
        let center = SessionNotificationCenter(authorization: .notDetermined)
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        await session.requestPermission()
        #expect(await center.requests == 0)
        await session.load()
        #expect(session.status?.schedule == .blocked)
        await session.requestPermission()
        #expect(await center.requests == 1)
        #expect(session.status?.authorization == .authorized)
        #expect(session.status?.schedule == .pending(try .init(time: time, timeZoneID: "UTC")))
        #expect(!session.failed)
        await store.setFailure(read: true)
        await session.requestPermission()
        #expect(session.failed)
        #expect(session.status?.authorization == .authorized)
    }

    @Test("Reconcile replaces a missing pending reminder, and a failed read keeps the last status")
    func reconcileRepairsSchedule() async throws {
        let time = try ReminderTimeOfDay(hour: 9, minute: 45)
        let enabled = try NativeNotificationPreferences(
            dailyLoggingEnabled: true, time: time, timeZoneID: "Europe/Berlin")
        let store = SessionNotificationStore(value: enabled)
        let center = SessionNotificationCenter(authorization: .authorized)
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        await session.reconcile()
        #expect(await center.replacements == 0)
        await session.load()
        #expect(session.status?.schedule == .needsReconciliation)
        await session.reconcile()
        let expected = try NativeDailyLoggingSchedule(time: time, timeZoneID: "Europe/Berlin")
        #expect(session.status?.schedule == .pending(expected))
        #expect(await center.replacements == 1)
        await store.setFailure(read: true)
        await session.reconcile()
        #expect(session.failed)
        #expect(session.status?.schedule == .pending(expected))
    }

    @Test("A saved zone that matched the old device zone follows the device; another saved zone stays")
    func followDeviceTimeZone() async throws {
        let time = try ReminderTimeOfDay(hour: 22, minute: 0)
        let berlin = try NativeNotificationPreferences(
            dailyLoggingEnabled: true, time: time, timeZoneID: "Europe/Berlin")
        let store = SessionNotificationStore(value: berlin)
        let center = SessionNotificationCenter(authorization: .authorized)
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        #expect(!(await session.followDeviceTimeZone("Asia/Tbilisi", previous: "Europe/Berlin")))
        await session.load()
        #expect(await session.followDeviceTimeZone("Asia/Tbilisi", previous: "Europe/Berlin"))
        #expect(session.status?.preferences.timeZoneID == "Asia/Tbilisi")
        #expect(session.status?.preferences.revision == Revision(1))
        #expect(await center.pending == (try .init(time: time, timeZoneID: "Asia/Tbilisi")))
        #expect(await session.followDeviceTimeZone("America/New_York", previous: "Europe/Berlin"))
        #expect(session.status?.preferences.timeZoneID == "Asia/Tbilisi")
        #expect(await store.saves == 1)
        await store.setFailure(read: true)
        #expect(!(await session.followDeviceTimeZone("UTC", previous: "Asia/Tbilisi")))
        #expect(session.failed)
        #expect(session.status?.preferences.timeZoneID == "Asia/Tbilisi")
    }

    @Test("A running read blocks other work, and a second retire waits for the first")
    func busyAndRetiringRefuseWork() async throws {
        let store = SessionNotificationStore(value: try .fresh(), pauseFirstRead: true)
        let center = SessionNotificationCenter(authorization: .authorized)
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        let firstLoad = Task { await session.load() }
        guard await waitUntil("the first read", { await store.reads > 0 }) else {
            await store.release()
            await firstLoad.value
            return
        }
        #expect(session.busy)
        await session.load()
        #expect(await store.reads == 1)
        let retire = Task { await session.retire() }
        guard await waitUntil("the retire to start", { session.retiring }) else {
            await store.release()
            await firstLoad.value
            _ = await retire.value
            return
        }
        #expect(!(await session.retire()))
        await store.release()
        await firstLoad.value
        #expect(await retire.value)
        #expect(!session.retiring && !session.busy)
        #expect(await center.removals == 1)
        await session.load()
        #expect(session.failed)
        #expect(await store.reads == 1)
    }
}

private actor SessionNotificationStore: NativeNotificationStore {
    private var value: NativeNotificationPreferences
    private var failRead = false
    private var failSave = false
    private var pauseRead: Bool
    private var gate: CheckedContinuation<Void, Never>?
    private(set) var reads = 0
    private(set) var saves = 0
    init(value: NativeNotificationPreferences, pauseFirstRead: Bool = false) {
        self.value = value
        pauseRead = pauseFirstRead
    }
    func setFailure(read: Bool = false, save: Bool = false) {
        failRead = read
        failSave = save
    }
    func release() {
        gate?.resume()
        gate = nil
    }
    func read() async throws -> NativeNotificationPreferences {
        reads += 1
        if pauseRead {
            pauseRead = false
            await withCheckedContinuation { gate = $0 }
        }
        if failRead { throw DomainValidationError.invalidState("controlled read failure") }
        return value
    }
    func save(
        _ proposed: NativeNotificationPreferences, expectedRevision: Revision
    ) throws -> NativeNotificationPreferences {
        if failSave { throw DomainValidationError.invalidState("controlled save failure") }
        guard expectedRevision == value.revision else { throw DomainValidationError.conflict }
        saves += 1
        value = try .init(
            dailyLoggingEnabled: proposed.dailyLoggingEnabled, time: proposed.time,
            timeZoneID: proposed.timeZoneID, language: proposed.language, revision: value.revision.advanced())
        return value
    }
}

private actor SessionNotificationCenter: NativeNotificationCenter {
    private var state: NativeNotificationAuthorization
    private(set) var pending: NativeDailyLoggingSchedule?
    private(set) var requests = 0
    private(set) var replacements = 0
    private(set) var removals = 0
    init(authorization: NativeNotificationAuthorization) { state = authorization }
    func authorization() -> NativeNotificationAuthorization { state }
    func requestAuthorization() -> NativeNotificationAuthorization {
        requests += 1
        state = .authorized
        return state
    }
    func replaceDailyLogging(_ schedule: NativeDailyLoggingSchedule) {
        replacements += 1
        pending = schedule
    }
    func removeDailyLogging() {
        removals += 1
        pending = nil
    }
    func pendingDailyLogging() -> NativeDailyLoggingSchedule? { pending }
}
