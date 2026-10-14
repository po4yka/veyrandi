import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Native daily logging notification control")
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
            revision: expectedRevision.advanced())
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
    func setLostAcknowledgement(_ value: Bool) { lostAcknowledgement = value }
    func setPermission(_ value: NativeNotificationAuthorization) { permission = value }
    func authorization() -> NativeNotificationAuthorization { permission }
    func requestAuthorization() -> NativeNotificationAuthorization { requests += 1; return permission }
    func replaceDailyLogging(_ schedule: NativeDailyLoggingSchedule) throws {
        replacements += 1; pending = schedule
        if lostAcknowledgement { throw DomainValidationError.invalidState("test unknown queue acknowledgement") }
    }
    func removeDailyLogging() { removals += 1; pending = nil }
    func pendingDailyLogging() -> NativeDailyLoggingSchedule? { pending }
}
