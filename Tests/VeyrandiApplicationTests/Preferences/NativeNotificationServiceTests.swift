import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Native daily logging notification control", .timeLimit(.minutes(1)))
struct NativeNotificationServiceTests {
    @Test func explicitOptInPersistsAndReadsBackOneOwnedScheduleWithoutPrompt() async throws {
        let store = try NotificationTestStore()
        let center = NotificationTestCenter()
        let service = NativeNotificationService(store: store, center: center)
        let initial = try await service.read()
        #expect(!initial.preferences.dailyLoggingEnabled)
        #expect(await center.requests == 0)
        #expect(await center.replacements == 0)
        let desired = try NativeNotificationPreferences(
            dailyLoggingEnabled: true, time: .init(hour: 21, minute: 15), timeZoneID: "Asia/Tbilisi")
        let result = try await service.apply(desired)
        #expect(result.preferences.dailyLoggingEnabled)
        #expect(result.preferences.time == desired.time)
        #expect(result.preferences.timeZoneID == desired.timeZoneID)
        #expect(result.preferences.revision == Revision(1))
        #expect(result.authorization == .authorized)
        #expect(result.schedule == .pending(try .init(time: desired.time, timeZoneID: desired.timeZoneID)))
        #expect(await center.requests == 0)
        #expect(await center.replacements == 1)
        #expect(try await store.read() == result.preferences)
    }
    @Test func deviceTimeZoneChangeMovesAFollowingReminderToTheSameLocalTime() async throws {
        let store = try NotificationTestStore()
        let center = NotificationTestCenter()
        let service = NativeNotificationService(store: store, center: center)
        let time = try ReminderTimeOfDay(hour: 21, minute: 15)
        _ = try await service.apply(
            try .init(dailyLoggingEnabled: true, time: time, timeZoneID: "Europe/Berlin", language: .russian))
        let moved = try await service.followDeviceTimeZone("Asia/Tokyo", previous: "Europe/Berlin")
        #expect(moved.preferences.timeZoneID == "Asia/Tokyo")
        #expect(moved.preferences.time == time)
        #expect(moved.preferences.language == .russian)
        #expect(moved.preferences.revision == Revision(2))
        #expect(moved.schedule == .pending(try .init(time: time, timeZoneID: "Asia/Tokyo", language: .russian)))
        #expect(await center.replacements == 2)
        await #expect(throws: DomainValidationError.self) {
            try await service.followDeviceTimeZone("EST", previous: "Asia/Tokyo")
        }
        #expect(try await store.read() == moved.preferences)
        #expect(await center.replacements == 2)
    }

    @Test func deviceTimeZoneChangeKeepsAnExplicitlyChosenZone() async throws {
        let store = try NotificationTestStore()
        let center = NotificationTestCenter()
        let service = NativeNotificationService(store: store, center: center)
        let chosen = try await service.apply(
            try .init(dailyLoggingEnabled: true, time: .init(hour: 8, minute: 0), timeZoneID: "Asia/Tbilisi"))
        let result = try await service.followDeviceTimeZone("Asia/Tokyo", previous: "Europe/Berlin")
        #expect(result.preferences == chosen.preferences)
        #expect(result.schedule == chosen.schedule)
        #expect(await center.replacements == 1)
    }

    @Test func deniedPermissionKeepsSavedOptInWithoutPromptOrPendingSuccess() async throws {
        let store = try NotificationTestStore()
        let center = NotificationTestCenter()
        await center.setPermission(.denied)
        let service = NativeNotificationService(store: store, center: center)
        let proposed = try NativeNotificationPreferences(
            dailyLoggingEnabled: true, time: .init(hour: 20, minute: 0), timeZoneID: "UTC")
        let result = try await service.apply(proposed)
        #expect(result.preferences.dailyLoggingEnabled)
        #expect(result.authorization == .denied)
        #expect(result.schedule == .blocked)
        #expect(await center.requests == 0)
        #expect(await center.replacements == 0)
        #expect(await center.pending == nil)
    }

    @Test func failedPreferenceNeverChangesTheQueueOrAcceptedChoice() async throws {
        let store = try NotificationTestStore()
        let center = NotificationTestCenter()
        let service = NativeNotificationService(store: store, center: center)
        let before = try await store.read()
        await store.setFailure(true)
        let proposed = try NativeNotificationPreferences(
            dailyLoggingEnabled: true, time: .init(hour: 20, minute: 0), timeZoneID: "UTC")
        var failed = false
        do { _ = try await service.apply(proposed) } catch { failed = true }
        #expect(failed)
        #expect(try await store.read() == before)
        #expect(await center.replacements == 0)
        #expect(await center.requests == 0)
    }

    @Test func lostQueueAcknowledgementReadsTheOriginalPendingWithoutAnotherReplace() async throws {
        let store = try NotificationTestStore()
        let center = NotificationTestCenter()
        let service = NativeNotificationService(store: store, center: center)
        await center.setLostAcknowledgement(true)
        let proposed = try NativeNotificationPreferences(
            dailyLoggingEnabled: true, time: .init(hour: 20, minute: 0), timeZoneID: "UTC")
        let unknown = try await service.apply(proposed)
        #expect(unknown.schedule == .unknown)
        #expect(unknown.preferences.dailyLoggingEnabled)
        #expect(await center.replacements == 1)
        await center.setLostAcknowledgement(false)
        let recovered = try await service.reconcile()
        #expect(recovered.preferences == unknown.preferences)
        #expect(recovered.schedule == .pending(try .init(time: proposed.time, timeZoneID: proposed.timeZoneID)))
        #expect(await center.replacements == 1)
        #expect(await center.requests == 0)
    }

    @Test(.timeLimit(.minutes(1)))
    func retirementRemovesTheLastInFlightReplacementAndRejectsFurtherChanges() async throws {
        let store = try NotificationTestStore()
        let center = PausedNotificationTestCenter()
        let service = NativeNotificationService(store: store, center: center)
        let proposed = try NativeNotificationPreferences(
            dailyLoggingEnabled: true, time: .init(hour: 20, minute: 0), timeZoneID: "UTC")
        let applying = Task { try await service.apply(proposed) }
        let started = await center.waitForReplacement()
        #expect(started)
        let retiring = Task { try await service.retire() }
        let deadline = ContinuousClock.now.advanced(by: .seconds(2))
        while await !service.isRetired, ContinuousClock.now < deadline { await Task.yield() }
        let retired = await service.isRetired
        await center.releaseReplacement()
        _ = try await applying.value
        try await retiring.value
        #expect(retired)
        #expect(await center.pending == nil, "Retirement must remove a replacement accepted after exit started.")
        #expect(await center.removals == 1)
        let accepted = try await store.read()
        var rejected = false
        do { _ = try await service.apply(accepted) } catch { rejected = true }
        #expect(rejected)
        #expect(try await store.read() == accepted)
        #expect(await center.replacements == 1)
    }

    @Test func idleRetirementRemovesOnlyTheOwnedQueueWithoutChangingPreferencesOrRequestingPermission() async throws {
        let store = try NotificationTestStore()
        let center = NotificationTestCenter()
        let service = NativeNotificationService(store: store, center: center)
        let accepted = try await store.read()
        try await service.retire()
        #expect(await service.isRetired)
        #expect(await center.pending == nil)
        #expect(await center.removals == 1)
        #expect(await center.replacements == 0)
        #expect(await center.requests == 0)
        #expect(try await store.read() == accepted)
        var rejected = false
        do { _ = try await service.requestPermission() } catch { rejected = true }
        #expect(rejected)
        #expect(await center.requests == 0)
    }

    @Test func failedRetirementKeepsAuthorityRetiredAndCanRetryOwnedCleanup() async throws {
        let store = try NotificationTestStore()
        let center = NotificationTestCenter()
        let service = NativeNotificationService(store: store, center: center)
        let desired = try NativeNotificationPreferences(
            dailyLoggingEnabled: true, time: .init(hour: 21, minute: 15), timeZoneID: "UTC")
        let accepted = try await service.apply(desired)
        await center.setRemovalFailure(true)
        var failed = false
        do { try await service.retire() } catch { failed = true }
        #expect(failed)
        #expect(await service.isRetired)
        #expect(await center.pending == (try .init(time: desired.time, timeZoneID: desired.timeZoneID)))
        #expect(await center.removals == 1)
        var rejected = false
        do { _ = try await service.apply(accepted.preferences) } catch { rejected = true }
        #expect(rejected)
        await center.setRemovalFailure(false)
        try await service.retire()
        #expect(await center.pending == nil)
        #expect(await center.removals == 2)
        #expect(await center.replacements == 1)
        #expect(await center.requests == 0)
        #expect(try await store.read() == accepted.preferences)
    }

}

private actor PausedNotificationTestCenter: NativeNotificationCenter {
    private var completion: CheckedContinuation<Void, Never>?
    private(set) var replacements = 0
    private(set) var removals = 0
    private(set) var pending: NativeDailyLoggingSchedule?
    func authorization() -> NativeNotificationAuthorization { .authorized }
    func requestAuthorization() -> NativeNotificationAuthorization { .authorized }
    func pendingDailyLogging() -> NativeDailyLoggingSchedule? { pending }
    private var replacementWatchers: [AsyncStream<Void>.Continuation] = []
    func replaceDailyLogging(_ schedule: NativeDailyLoggingSchedule) async {
        replacements += 1
        let watchers = replacementWatchers
        replacementWatchers = []
        for watcher in watchers { watcher.finish() }
        await withCheckedContinuation { completion = $0 }
        pending = schedule
    }
    func removeDailyLogging() { removals += 1; pending = nil }
    func waitForReplacement() async -> Bool {
        if replacements == 0 {
            let (started, continuation) = AsyncStream<Void>.makeStream()
            replacementWatchers.append(continuation)
            for await _ in started {}
        }
        return replacements > 0
    }
    func releaseReplacement() { completion?.resume(); completion = nil }
}

actor NotificationTestStore: NativeNotificationStore {
    var value: NativeNotificationPreferences
    var fails = false
    func setFailure(_ value: Bool) { fails = value }
    init() throws { value = try .fresh() }
    func read() throws -> NativeNotificationPreferences { value }
    func save(
        _ value: NativeNotificationPreferences, expectedRevision: Revision
    ) throws -> NativeNotificationPreferences {
        guard !fails, self.value.revision == expectedRevision else { throw DomainValidationError.conflict }
        self.value = try .init(
            dailyLoggingEnabled: value.dailyLoggingEnabled, time: value.time, timeZoneID: value.timeZoneID,
            language: value.language, revision: expectedRevision.advanced())
        return self.value
    }
}

actor NotificationTestCenter: NativeNotificationCenter {
    var requests = 0
    var replacements = 0
    var removals = 0
    var permission = NativeNotificationAuthorization.authorized
    var pending: NativeDailyLoggingSchedule?
    var lostAcknowledgement = false
    var removalFails = false
    func setLostAcknowledgement(_ value: Bool) { lostAcknowledgement = value }
    func setRemovalFailure(_ value: Bool) { removalFails = value }
    func setPermission(_ value: NativeNotificationAuthorization) { permission = value }
    func authorization() -> NativeNotificationAuthorization { permission }
    func requestAuthorization() -> NativeNotificationAuthorization { requests += 1; return permission }
    func replaceDailyLogging(_ schedule: NativeDailyLoggingSchedule) throws {
        replacements += 1; pending = schedule
        if lostAcknowledgement { throw DomainValidationError.invalidState("test unknown queue acknowledgement") }
    }
    func removeDailyLogging() throws {
        removals += 1
        if removalFails { throw DomainValidationError.invalidState("controlled cleanup failure") }
        pending = nil
    }
    func pendingDailyLogging() -> NativeDailyLoggingSchedule? { pending }
}
