import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Durable native daily logging preferences")
struct NativeNotificationStoreTests {
    @Test func acceptedTimeAndZoneReopenWithCheckedRevision() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("notifications.sqlite")
        let store = try SwiftDataNotificationStore(storeURL: url)
        let initial = try await store.read()
        #expect(!initial.dailyLoggingEnabled)
        let proposed = try NativeNotificationPreferences(
            dailyLoggingEnabled: true, time: .init(hour: 21, minute: 15), timeZoneID: "Asia/Tbilisi",
            revision: initial.revision)
        do {
            let accepted = try await store.save(proposed, expectedRevision: initial.revision)
            #expect(accepted.revision == Revision(1))
            let reopened = try SwiftDataNotificationStore(storeURL: url)
            #expect(try await reopened.read() == accepted)
            #expect(accepted.time == proposed.time)
            #expect(accepted.timeZoneID == proposed.timeZoneID)
            #expect(accepted.dailyLoggingEnabled)
        } catch {
            Issue.record(error, "The original local preference must be durably accepted and reopen")
        }
    }
    @Test func aNewReminderStartsInTheDeviceTimeZone() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let zone = try #require(TimeZone(identifier: "Asia/Tbilisi"))
        let store = try SwiftDataNotificationStore(
            storeURL: directory.appendingPathComponent("notifications.sqlite"), deviceTimeZone: { zone })
        #expect(try await store.read().timeZoneID == "Asia/Tbilisi")
    }
    @Test func deniedDiskSaveRollsBackTheOriginalPreference() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("notifications.sqlite")
        let store = try SwiftDataNotificationStore(storeURL: url)
        let initial = try await store.read()
        let before = try await store.save(
            try .init(
                dailyLoggingEnabled: true, time: .init(hour: 21, minute: 15), timeZoneID: "Asia/Tbilisi",
                language: .russian, revision: initial.revision), expectedRevision: initial.revision)
        let readonly = try SwiftDataNotificationStore(storeURL: url, storageAllowsSave: false)
        let proposed = try NativeNotificationPreferences(
            dailyLoggingEnabled: false, time: before.time, timeZoneID: before.timeZoneID, revision: before.revision)
        var failed = false
        do { _ = try await readonly.save(proposed, expectedRevision: before.revision) } catch { failed = true }
        #expect(failed)
        #expect(try await readonly.read() == before)
        let reopened = try SwiftDataNotificationStore(storeURL: url)
        #expect(try await reopened.read() == before)
    }

    @Test func stalePreferenceFromAnotherStoreCannotOverwriteAcceptedSchedule() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("notifications.sqlite")
        let first = try SwiftDataNotificationStore(storeURL: url)
        let second = try SwiftDataNotificationStore(storeURL: url)
        let original = try await second.read()
        let accepted = try await first.save(
            try .init(
                dailyLoggingEnabled: true, time: .init(hour: 21, minute: 15), timeZoneID: "Asia/Tbilisi",
                revision: original.revision), expectedRevision: original.revision)
        var rejected = false
        do { _ = try await second.save(original, expectedRevision: original.revision) } catch { rejected = true }
        #expect(rejected)
        #expect(try await second.read() == accepted)
    }

}
