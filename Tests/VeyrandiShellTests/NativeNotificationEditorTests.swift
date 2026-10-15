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
}

@MainActor
struct NativeNotificationRetryBoundaryTests {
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
        await session.load()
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
    func authorization() -> NativeNotificationAuthorization { .notDetermined }
    func requestAuthorization() -> NativeNotificationAuthorization { mutations += 1; return .authorized }
    func replaceDailyLogging(_ schedule: NativeDailyLoggingSchedule) { mutations += 1 }
    func removeDailyLogging() { mutations += 1 }
    func pendingDailyLogging() -> NativeDailyLoggingSchedule? { nil }
}
