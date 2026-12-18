import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
private func waitUntil(_ what: String, _ condition: () async -> Bool) async -> Bool {
    for _ in 0..<100_000 {
        if await condition() { return true }
        await Task.yield()
    }
    Issue.record("Timed out waiting for \(what)")
    return false
}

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

    @Test("A change during a slow save that fails is saved next, and the last value wins")
    func lastChangeWinsAfterSlowFailedSave() async throws {
        let store = SessionNotificationStore(value: try .fresh())
        let center = SessionNotificationCenter(authorization: .authorized)
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        await session.load()
        await store.holdNextSave(failing: 1)
        let first = try ReminderTimeOfDay(hour: 21, minute: 0)
        let last = try ReminderTimeOfDay(hour: 21, minute: 1)
        let running = Task { await session.apply(enabled: true, time: first, zone: "UTC", language: .english) }
        guard await waitUntil("the slow save", { await store.holding }) else { return }
        #expect(await session.apply(enabled: true, time: last, zone: "UTC", language: .english))
        #expect(session.requestedEnabled == true)
        await store.release()
        #expect(await running.value)
        #expect(session.requestedEnabled == nil)
        #expect(session.status?.preferences.time == last)
        #expect(await center.pending?.time == last)
        #expect(await store.attempts == 2)
        #expect(await store.saves == 1)
        #expect(!session.failed && !session.busy)
    }

    @Test("A queued time change keeps a zone that an earlier save set")
    func queuedTimeKeepsNewerZone() async throws {
        let store = SessionNotificationStore(value: try .fresh())
        let center = SessionNotificationCenter(authorization: .authorized)
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        await session.load()
        await store.holdNextSave(failing: 0)
        let running = Task { await session.apply(enabled: true, zone: "Asia/Tbilisi", language: .english) }
        guard await waitUntil("the slow save", { await store.holding }) else { return }
        let time = try ReminderTimeOfDay(hour: 9, minute: 45)
        #expect(await session.apply(time: time, language: .english))
        await store.release()
        #expect(await running.value)
        #expect(session.status?.preferences.timeZoneID == "Asia/Tbilisi")
        #expect(session.status?.preferences.time == time)
        #expect(session.status?.preferences.dailyLoggingEnabled == true)
        #expect(await store.saves == 2)
    }

    @Test("A failed change is saved with a queued change to another field")
    func failedChangeJoinsQueuedChange() async throws {
        let store = SessionNotificationStore(value: try .fresh())
        let center = SessionNotificationCenter(authorization: .authorized)
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        await session.load()
        await store.holdNextSave(failing: 1)
        let time = try ReminderTimeOfDay(hour: 21, minute: 0)
        let running = Task { await session.apply(time: time, language: .english) }
        guard await waitUntil("the slow save", { await store.holding }) else { return }
        #expect(await session.apply(zone: "Asia/Tbilisi", language: .english))
        await store.release()
        #expect(await running.value)
        #expect(session.status?.preferences.time == time)
        #expect(session.status?.preferences.timeZoneID == "Asia/Tbilisi")
        #expect(await store.attempts == 2)
    }

    @Test("Two failed saves show the failure once and do not try again")
    func failedSavesDoNotLoop() async throws {
        let store = SessionNotificationStore(value: try .fresh())
        let center = SessionNotificationCenter(authorization: .authorized)
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        await session.load()
        let loaded = session.status
        await store.holdNextSave(failing: 2)
        let first = try ReminderTimeOfDay(hour: 7, minute: 0)
        let last = try ReminderTimeOfDay(hour: 7, minute: 5)
        let running = Task { await session.apply(enabled: true, time: first, zone: "UTC", language: .english) }
        guard await waitUntil("the slow save", { await store.holding }) else { return }
        _ = await session.apply(enabled: true, time: last, zone: "UTC", language: .english)
        await store.release()
        #expect(!(await running.value))
        #expect(session.failed && !session.busy)
        #expect(session.status == loaded)
        #expect(await store.attempts == 2)
        for _ in 0..<100 { await Task.yield() }
        #expect(await store.attempts == 2)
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
    private(set) var attempts = 0
    private(set) var holding = false
    private var holdSave = false
    private var failingSaves = 0
    func holdNextSave(failing count: Int) {
        holdSave = true
        failingSaves = count
    }
    init(value: NativeNotificationPreferences, pauseFirstRead: Bool = false) {
        self.value = value
        pauseRead = pauseFirstRead
    }
    func setFailure(read: Bool = false, save: Bool = false) {
        failRead = read
        failSave = save
    }
    func release() {
        holding = false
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
    ) async throws -> NativeNotificationPreferences {
        attempts += 1
        if holdSave {
            holdSave = false
            holding = true
            await withCheckedContinuation { gate = $0 }
        }
        if failingSaves > 0 {
            failingSaves -= 1
            throw DomainValidationError.invalidState("controlled slow save failure")
        }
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
