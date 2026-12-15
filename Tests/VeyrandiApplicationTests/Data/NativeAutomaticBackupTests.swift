import Foundation
import Testing
import VeyrandiApplication

@Suite("Automatic encrypted backup on this device")
struct NativeAutomaticBackupTests {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = .gmt
        return value
    }
    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute)) ?? .distantPast
    }

    @Test("A backup is due once after each 03:00, and never while the switch is off")
    func schedule() {
        #expect(NativeAutomaticBackupSchedule.isDue(at: date(11, 3, 5), last: nil, calendar: calendar))
        #expect(!NativeAutomaticBackupSchedule.isDue(at: date(11, 3, 5), last: date(11, 3, 1), calendar: calendar))
        #expect(!NativeAutomaticBackupSchedule.isDue(at: date(11, 2, 59), last: date(10, 3, 1), calendar: calendar))
        #expect(NativeAutomaticBackupSchedule.isDue(at: date(11, 3, 0), last: date(10, 3, 1), calendar: calendar))
        #expect(NativeAutomaticBackupSchedule.nextRun(after: date(11, 3, 5), calendar: calendar) == date(12, 3))
        #expect(NativeAutomaticBackupSchedule.nextRun(after: date(11, 2), calendar: calendar) == date(11, 3))
    }

    @Test func aSkippedThreeAMUsesOneBoundary() throws {
        var helsinki = calendar
        helsinki.timeZone = try #require(TimeZone(identifier: "Europe/Helsinki"))
        let last = try #require(helsinki.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 3, minute: 30)))
        let before = try #require(
            helsinki.date(from: DateComponents(year: 2026, month: 3, day: 29, hour: 2, minute: 30)))
        let after = try #require(helsinki.date(from: DateComponents(year: 2026, month: 3, day: 29, hour: 4)))
        #expect(!NativeAutomaticBackupSchedule.isDue(at: before, last: last, calendar: helsinki))
        #expect(NativeAutomaticBackupSchedule.nextRun(after: before, calendar: helsinki) == after)
        #expect(NativeAutomaticBackupSchedule.isDue(at: after, last: last, calendar: helsinki))
        #expect(!NativeAutomaticBackupSchedule.isDue(at: after, last: after, calendar: helsinki))
    }

    @Test("Off by default: a due run makes no backup")
    func offByDefault() async throws {
        let store = AutomaticBackupTestStore()
        let service = NativeAutomaticBackupService(store: store, seal: AutomaticBackupTestSeal.seal)
        #expect(try await service.runIfDue(at: date(11, 4), calendar: calendar) == false)
        #expect(await store.backups().isEmpty)
    }

    @Test("A due run keeps one backup with its code, and the newest seven stay")
    func keepsNewestSeven() async throws {
        let store = AutomaticBackupTestStore()
        let service = NativeAutomaticBackupService(store: store, seal: AutomaticBackupTestSeal.seal)
        try await service.setEnabled(true)
        for day in 1...9 { #expect(try await service.runIfDue(at: date(day, 4), calendar: calendar)) }
        #expect(try await service.runIfDue(at: date(9, 5), calendar: calendar) == false)
        let kept = await store.backups()
        #expect(kept.count == NativeAutomaticBackupService.kept)
        #expect(kept.first?.createdAt == date(9, 4))
        #expect(try await store.recoveryCode(for: #require(kept.first).id) != nil)
        #expect(try await service.settings().lastBackup == date(9, 4))
    }

    @Test("Back up now runs while the switch is off, and a failure keeps the earlier backups")
    func backUpNowAndFailure() async throws {
        let store = AutomaticBackupTestStore()
        let service = NativeAutomaticBackupService(store: store, seal: AutomaticBackupTestSeal.seal)
        let first = try await service.backUpNow(at: date(11, 10))
        let failing = NativeAutomaticBackupService(store: store) { _ in throw AutomaticBackupTestSeal.Failure() }
        await #expect(throws: AutomaticBackupTestSeal.Failure.self) {
            _ = try await failing.backUpNow(at: date(11, 11))
        }
        #expect(await store.backups().map(\.id) == [first.id])
        #expect(try await service.settings().lastFailure == date(11, 11))
        #expect(try await service.settings().lastBackup == date(11, 10))
    }

    @Test("An automatic run copies outside the device, also after a kept backup, and never while the switch is off")
    func copiesOutside() async throws {
        let copies = AutomaticBackupTestCopies()
        let service = NativeAutomaticBackupService(
            store: AutomaticBackupTestStore(), seal: AutomaticBackupTestSeal.seal, copyOutside: { await copies.add() })
        _ = try await service.runIfDue(at: date(11, 4), calendar: calendar)
        #expect(await copies.total == 0)
        try await service.setEnabled(true)
        #expect(try await service.runIfDue(at: date(11, 4), calendar: calendar))
        #expect(try await service.runIfDue(at: date(11, 5), calendar: calendar) == false)
        #expect(await copies.total == 2)
        let failing = NativeAutomaticBackupService(
            store: AutomaticBackupTestStore(), seal: { _ in throw AutomaticBackupTestSeal.Failure() },
            copyOutside: { await copies.add() })
        try await failing.setEnabled(true)
        await #expect(throws: AutomaticBackupTestSeal.Failure.self) {
            _ = try await failing.runIfDue(at: date(11, 4), calendar: calendar)
        }
        #expect(await copies.total == 2)
    }

    @Test("Backups from before a restore of a space that could not open stay beyond the newest seven")
    func keepsBackupsBeforeARestore() async throws {
        let store = AutomaticBackupTestStore(), boundary = date(3, 0)
        let service = NativeAutomaticBackupService(
            store: store, seal: AutomaticBackupTestSeal.seal, keptBefore: { boundary })
        for day in 1...12 { _ = try await service.backUpNow(at: date(day, 4)) }
        #expect(await store.backups().map(\.createdAt) == ((6...12).reversed() + [2, 1]).map { date($0, 4) })
    }

    @Test("A switch turned off during a backup stays off")
    func switchChangedDuringBackupStays() async throws {
        let store = AutomaticBackupTestStore()
        let other = NativeAutomaticBackupService(store: store, seal: AutomaticBackupTestSeal.seal)
        try await other.setEnabled(true)
        let running = NativeAutomaticBackupService(store: store) { instant in
            try await other.setEnabled(false)
            return try await AutomaticBackupTestSeal.seal(instant)
        }
        #expect(try await running.runIfDue(at: date(11, 4), calendar: calendar))
        let settings = await store.settings()
        #expect(settings.enabled == false)
        #expect(settings.lastBackup == date(11, 4))
    }
}

actor AutomaticBackupTestCopies {
    private(set) var total = 0
    func add() { total += 1 }
}

enum AutomaticBackupTestSeal {
    struct Failure: Error {}
    @Sendable static func seal(_ instant: Date) async throws -> NativeProtectedBackup {
        .init(
            artifactID: UUID(), bytes: Data("sealed".utf8),
            recoveryCode: try NativeBackupRecoveryCode(keyMaterial: Data(repeating: 7, count: 32)))
    }
}

actor AutomaticBackupTestStore: NativeAutomaticBackupStore {
    private var value = NativeAutomaticBackupSettings()
    private var kept: [(NativeAutomaticBackup, NativeBackupRecoveryCode)] = []
    func settings() -> NativeAutomaticBackupSettings { value }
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
