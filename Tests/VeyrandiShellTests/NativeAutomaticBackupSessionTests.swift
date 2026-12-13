import Foundation
import Testing
import VeyrandiApplication
import VeyrandiUI

@MainActor
@Suite("Automatic backup session")
struct NativeAutomaticBackupSessionTests {
    private func session(
        store: SessionBackupStore = .init(), failing: Bool = false
    ) -> (NativeAutomaticBackupSession, SessionBackupStore) {
        let service = NativeAutomaticBackupService(store: store) { _ in
            if failing { throw SessionBackupStore.Failure.seal }
            return try .init(
                artifactID: UUID(), bytes: Data("sealed".utf8),
                recoveryCode: NativeBackupRecoveryCode(keyMaterial: Data(repeating: 9, count: 32)))
        }
        return (NativeAutomaticBackupSession(service: service, now: Date.init), store)
    }

    @Test("A new session is off, has no backups and no failure")
    func startsOff() {
        let (session, _) = session()
        #expect(!session.settings.enabled)
        #expect(session.backups.isEmpty)
        #expect(!session.failed)
        #expect(!session.busy)
    }

    @Test("Switching on is stored and shown after load")
    func setEnabled() async throws {
        let (session, store) = session()
        await session.setEnabled(true)
        #expect(session.settings.enabled)
        #expect(!session.failed)
        #expect(try await store.settings().enabled)
        await session.setEnabled(false)
        #expect(!session.settings.enabled)
    }

    @Test("Back up now lists a backup and records its time, even while the switch is off")
    func backUpNow() async {
        let (session, _) = session()
        await session.backUpNow()
        #expect(session.backups.count == 1)
        #expect(session.settings.lastBackup != nil)
        #expect(!session.settings.enabled)
        #expect(!session.failed)
        #expect(!session.busy)
    }

    @Test func removingTheSelectedBackupRefreshesTheListAndKeepsTheOtherCode() async throws {
        let (session, _) = session()
        await session.backUpNow()
        let earlier = try #require(session.backups.first)
        await session.backUpNow()
        let latest = try #require(session.backups.first)
        #expect(await session.remove(earlier))
        #expect(session.backups == [latest])
        #expect(await session.recoveryCode(for: earlier) == nil)
        #expect(await session.recoveryCode(for: latest) != nil)
    }

    @Test("A failed backup sets the failure and keeps earlier backups")
    func backUpNowFailure() async {
        let store = SessionBackupStore()
        let (good, _) = session(store: store)
        await good.backUpNow()
        let (bad, _) = session(store: store, failing: true)
        await bad.backUpNow()
        #expect(bad.settings.lastFailure != nil)
        #expect(bad.backups.count == 1)
        #expect(!bad.busy)
        #expect(bad.failed)
        #expect(bad.backupFailed)
    }

    @Test("A due run at launch makes a backup only when the switch is on")
    func runIfDue() async {
        let (session, _) = session()
        await session.runIfDue()
        #expect(session.backups.isEmpty)
        await session.setEnabled(true)
        await session.runIfDue()
        #expect(session.backups.count == 1)
        #expect(!session.busy)
    }

    @Test("Load shows a store failure and clears it when the store answers again")
    func loadFailure() async {
        let (session, store) = session()
        await store.setUnavailable(true)
        await session.load()
        #expect(session.failed)
        #expect(!session.backupFailed)
        await store.setUnavailable(false)
        await session.load()
        #expect(!session.failed)
    }

    @Test("The recovery code of a kept backup is available; an unknown backup has none")
    func recoveryCode() async throws {
        let (session, _) = session()
        await session.backUpNow()
        let backup = try #require(session.backups.first)
        #expect(await session.recoveryCode(for: backup) != nil)
        let stranger = NativeAutomaticBackup(id: UUID(), createdAt: .now, url: backup.url)
        #expect(await session.recoveryCode(for: stranger) == nil)
    }
}

actor SessionBackupStore: NativeAutomaticBackupStore {
    enum Failure: Error { case seal, unavailable }
    private var value = NativeAutomaticBackupSettings()
    private var kept: [(NativeAutomaticBackup, NativeBackupRecoveryCode)] = []
    private var unavailable = false
    func setUnavailable(_ flag: Bool) { unavailable = flag }
    func settings() throws -> NativeAutomaticBackupSettings {
        if unavailable { throw Failure.unavailable }
        return value
    }
    func updateSettings(_ update: @Sendable (inout NativeAutomaticBackupSettings) -> Void) { update(&value) }
    func backups() -> [NativeAutomaticBackup] { kept.map(\.0).sorted { $0.createdAt > $1.createdAt } }
    func keep(_ backup: NativeProtectedBackup, at instant: Date) -> NativeAutomaticBackup {
        let entry = NativeAutomaticBackup(
            id: backup.artifactID, createdAt: instant, url: URL(fileURLWithPath: "/synthetic/\(backup.artifactID)"))
        kept.append((entry, backup.recoveryCode))
        return entry
    }
    func recoveryCode(for id: UUID) -> NativeBackupRecoveryCode? { kept.first { $0.0.id == id }?.1 }
    func remove(_ id: UUID) { kept.removeAll { $0.0.id == id } }
}
