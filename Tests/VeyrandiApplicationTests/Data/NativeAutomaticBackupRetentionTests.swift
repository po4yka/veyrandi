import Foundation
import Testing
import VeyrandiApplication

@Suite("Automatic backup retention and result")
struct NativeAutomaticBackupRetentionTests {
    private func date(_ day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: 4)) ?? .distantPast
    }

    @Test("A backup made after the clock moved back is kept")
    func clockMovedBack() async throws {
        let store = AutomaticBackupTestStore()
        let service = NativeAutomaticBackupService(store: store, seal: AutomaticBackupTestSeal.seal)
        for day in 12...18 { _ = try await service.backUpNow(at: date(day)) }
        let made = try await service.backUpNow(at: date(1))
        let kept = await store.backups()
        #expect(kept.contains { $0.id == made.id })
        #expect(kept.count == NativeAutomaticBackupService.kept)
        #expect(!kept.contains { $0.createdAt == date(12) })
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func startRun(
        _ service: isolated NativeAutomaticBackupService, at instant: Date, calendar: Calendar
    ) -> Task<Bool, any Error> {
        Task.immediate { try await service.runIfDue(at: instant, calendar: calendar) }
    }

    @Test("Two due runs at the same time make one backup", .timeLimit(.minutes(1)))
    func concurrentDueRuns() async throws {
        let store = AutomaticBackupTestStore()
        let held = HeldRun()
        let service = NativeAutomaticBackupService(store: store) { instant in
            await held.hold()
            return try await AutomaticBackupTestSeal.seal(instant)
        }
        try await service.setEnabled(true)
        let instant = date(5)
        let first = await startRun(service, at: instant, calendar: calendar)
        let second = await startRun(service, at: instant, calendar: calendar)
        await held.untilHeld()
        held.release()
        let made = try await [first.value, second.value]
        #expect(made.filter { $0 }.count == 1)
        #expect(await store.backups().count == 1)
    }

    @Test("A settings file that cannot be written does not turn a kept backup into a failure")
    func settingsWriteFailure() async throws {
        let store = FailingSettingsStore()
        let service = NativeAutomaticBackupService(store: store, seal: AutomaticBackupTestSeal.seal)
        for day in 1...8 { _ = try await service.backUpNow(at: date(day)) }
        #expect(await store.backups().count == NativeAutomaticBackupService.kept)
    }
}

private final class HeldRun: Sendable {
    private let entered = AsyncStream<Void>.makeStream()
    private let released = AsyncStream<Void>.makeStream()
    func hold() async {
        entered.continuation.finish()
        for await _ in released.stream {}
    }
    func untilHeld() async { for await _ in entered.stream {} }
    func release() { released.continuation.finish() }
}

private actor FailingSettingsStore: NativeAutomaticBackupStore {
    struct Full: Error {}
    private let inner = AutomaticBackupTestStore()
    func settings() async -> NativeAutomaticBackupSettings { await inner.settings() }
    func updateSettings(_ update: @Sendable (inout NativeAutomaticBackupSettings) -> Void) throws { throw Full() }
    func backups() async -> [NativeAutomaticBackup] { await inner.backups() }
    func keep(_ backup: NativeProtectedBackup, at instant: Date) async -> NativeAutomaticBackup {
        await inner.keep(backup, at: instant)
    }
    func recoveryCode(for id: UUID) async -> NativeBackupRecoveryCode? { await inner.recoveryCode(for: id) }
    func remove(_ id: UUID) async { await inner.remove(id) }
}
