import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

struct NativeNotificationEditorTests {
    @Test("A retry initializes exact accepted input and later refresh preserves local edits")
    func retryAndLocalInput() throws {
        var editor = NativeNotificationEditor()
        editor.receive(nil)
        #expect(!editor.initialized)
        let accepted = try NativeNotificationPreferences(
            dailyLoggingEnabled: false, time: .init(hour: 21, minute: 37), timeZoneID: "Asia/Tbilisi")
        editor.receive(accepted)
        #expect(editor.initialized)
        #expect(editor.time == Date(timeIntervalSinceReferenceDate: 77_820))
        #expect(editor.zone == "Asia/Tbilisi")
        editor.time = Date(timeIntervalSinceReferenceDate: 31_320)
        editor.zone = "Europe/Berlin"
        let refreshed = try NativeNotificationPreferences(
            dailyLoggingEnabled: true, time: .init(hour: 22, minute: 15), timeZoneID: "UTC")
        editor.receive(refreshed)
        #expect(editor.time == Date(timeIntervalSinceReferenceDate: 31_320))
        #expect(editor.zone == "Europe/Berlin")
        #expect(accepted.time.hour == 21)
        #expect(accepted.time.minute == 37)
        #expect(!accepted.dailyLoggingEnabled)
    }

    @Test("A result that arrives while a newer change waits does not replace the newer change")
    func resultDuringQueuedChangeKeepsTheNewerValue() throws {
        var editor = NativeNotificationEditor()
        editor.receive(
            try NativeNotificationPreferences(
                dailyLoggingEnabled: true, time: .init(hour: 20, minute: 0), timeZoneID: "UTC"))
        #expect(!editor.changed)
        let eightPM = editor.time
        editor.time = Date(timeIntervalSinceReferenceDate: 75_600)
        #expect(editor.timeChanged && !editor.zoneChanged)
        editor.markSent()
        editor.time = eightPM
        #expect(editor.timeChanged)
        editor.markSent()
        editor.receive(
            try NativeNotificationPreferences(
                dailyLoggingEnabled: true, time: .init(hour: 21, minute: 0), timeZoneID: "UTC"),
            following: false)
        #expect(editor.time == eightPM)
        #expect(!editor.changed)
        editor.receive(
            try NativeNotificationPreferences(
                dailyLoggingEnabled: true, time: .init(hour: 21, minute: 0), timeZoneID: "UTC"))
        #expect(editor.time == Date(timeIntervalSinceReferenceDate: 75_600))
        #expect(!editor.changed)
    }

    @Test("A change that the save has not seen yet stays when the save ends")
    func unsentChangeStaysWhenTheSaveEnds() throws {
        var editor = NativeNotificationEditor()
        editor.receive(
            try NativeNotificationPreferences(
                dailyLoggingEnabled: true, time: .init(hour: 20, minute: 0), timeZoneID: "UTC"))
        let eightPM = editor.time
        editor.time = Date(timeIntervalSinceReferenceDate: 75_600)
        editor.markSent()
        editor.time = eightPM
        editor.receive(
            try NativeNotificationPreferences(
                dailyLoggingEnabled: true, time: .init(hour: 21, minute: 0), timeZoneID: "UTC"))
        #expect(editor.time == eightPM)
        #expect(editor.timeChanged)
    }

    @Test("A field without a local edit follows the accepted settings, so a followed device zone is not undone")
    func uneditedFieldFollowsAcceptedSettings() throws {
        var editor = NativeNotificationEditor()
        editor.receive(
            try NativeNotificationPreferences(
                dailyLoggingEnabled: true, time: .init(hour: 21, minute: 37), timeZoneID: "Europe/Berlin"))
        editor.time = Date(timeIntervalSinceReferenceDate: 31_320)
        editor.receive(
            try NativeNotificationPreferences(
                dailyLoggingEnabled: true, time: .init(hour: 21, minute: 37), timeZoneID: "Asia/Tbilisi"))
        #expect(editor.zone == "Asia/Tbilisi")
        #expect(editor.time == Date(timeIntervalSinceReferenceDate: 31_320))
    }
}

@MainActor
struct NativeNotificationRetryBoundaryTests {
    @Test("Retirement cleanup failure remains retryable without loading, prompting, or saving preferences")
    func retirementFailureThenRetry() async throws {
        let accepted = try NativeNotificationPreferences.fresh()
        let store = RetryNotificationStore(value: accepted)
        let center = RetryNotificationCenter(failFirstRemoval: true)
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        #expect(!(await session.retire()))
        #expect(session.failed)
        #expect(!session.retiring)
        #expect(await center.mutations == 1)
        #expect(await session.retire())
        #expect(!session.failed)
        #expect(!session.retiring)
        #expect(session.status == nil)
        #expect(await store.reads == 0)
        #expect(await store.saves == 0)
        #expect(await center.mutations == 2)
    }

    @Test("The failed real session read can retry without writing or asking for permission")
    func failedReadThenRetry() async throws {
        let accepted = try NativeNotificationPreferences(
            dailyLoggingEnabled: false, time: .init(hour: 21, minute: 37), timeZoneID: "Asia/Tbilisi")
        let store = RetryNotificationStore(value: accepted)
        let center = RetryNotificationCenter()
        let session = NativeNotificationSession(service: .init(store: store, center: center))
        var editor = NativeNotificationEditor()
        await session.load()
        editor.receive(session.status?.preferences)
        #expect(session.failed)
        #expect(session.status == nil)
        #expect(!editor.initialized)
        await session.load()
        editor.receive(session.status?.preferences)
        #expect(!session.failed)
        #expect(session.status?.preferences == accepted)
        #expect(editor.initialized)
        #expect(editor.time == Date(timeIntervalSinceReferenceDate: 77_820))
        #expect(editor.zone == "Asia/Tbilisi")
        #expect(await store.saves == 0)
        #expect(await center.mutations == 0)
        editor.time = Date(timeIntervalSinceReferenceDate: 31_320)
        editor.zone = "Europe/Berlin"
        await center.changePermission(.denied)
        await session.load()
        #expect(session.status?.authorization == .denied)
        #expect(session.status?.schedule == .off)
        await center.changePermission(.authorized)
        await session.load()
        #expect(session.status?.authorization == .authorized)
        #expect(session.status?.schedule == .off)
        #expect(await center.mutations == 0)
        editor.receive(session.status?.preferences)
        #expect(editor.time == Date(timeIntervalSinceReferenceDate: 31_320))
        #expect(editor.zone == "Europe/Berlin")
        #expect(session.status?.preferences == accepted)
        #expect(await store.saves == 0)
    }
}

private actor RetryNotificationStore: NativeNotificationStore {
    typealias Preferences = NativeNotificationPreferences
    let value: NativeNotificationPreferences
    var reads = 0
    var saves = 0
    init(value: NativeNotificationPreferences) { self.value = value }
    func read() throws -> NativeNotificationPreferences {
        reads += 1
        if reads == 1 { throw DomainValidationError.invalidState("controlled first read") }
        return value
    }
    func save(_ value: Preferences, expectedRevision: Revision) throws -> Preferences {
        saves += 1
        throw DomainValidationError.invalidState("retry must not write")
    }
}

private actor RetryNotificationCenter: NativeNotificationCenter {
    var mutations = 0
    private var removalFailures: Int
    init(failFirstRemoval: Bool = false) { removalFailures = failFirstRemoval ? 1 : 0 }
    private var permission = NativeNotificationAuthorization.notDetermined
    func authorization() -> NativeNotificationAuthorization { permission }
    func changePermission(_ value: NativeNotificationAuthorization) { permission = value }
    func requestAuthorization() -> NativeNotificationAuthorization { mutations += 1; return .authorized }
    func replaceDailyLogging(_ schedule: NativeDailyLoggingSchedule) { mutations += 1 }
    func removeDailyLogging() throws {
        mutations += 1
        if removalFailures > 0 {
            removalFailures -= 1
            throw DomainValidationError.invalidState("controlled cleanup failure")
        }
    }
    func pendingDailyLogging() -> NativeDailyLoggingSchedule? { nil }
}
