public import Foundation
public import Observation
public import VeyrandiApplication

@MainActor @Observable
public final class NativeAutomaticBackupSession {
    public private(set) var settings = NativeAutomaticBackupSettings()
    public private(set) var backups: [NativeAutomaticBackup] = []
    public private(set) var busy = false
    public private(set) var failed = false
    public private(set) var backupFailed = false
    public private(set) var saveFailed = false
    private let service: NativeAutomaticBackupService
    private let now: @Sendable () -> Date

    public init(service: NativeAutomaticBackupService, now: @escaping @Sendable () -> Date) {
        self.service = service
        self.now = now
    }

    public func load() async {
        do {
            settings = try await service.settings()
            backups = try await service.backups()
            failed = false
        } catch { failed = true }
    }

    public func setEnabled(_ enabled: Bool) async {
        if let worked = await run({ try await service.setEnabled(enabled) }) { saveFailed = !worked }
    }

    public func runIfDue() async {
        guard !busy else { return }
        busy = true
        var worked = true
        do { _ = try await service.runIfDue(at: now(), calendar: .current) } catch { worked = false }
        busy = false
        await load()
        if !worked { failed = true }
    }

    public func backUpNow() async {
        if let worked = await run({ _ = try await service.backUpNow(at: now()) }) { backupFailed = !worked }
    }

    public func remove(_ backup: NativeAutomaticBackup) async -> Bool {
        await run { try await service.remove(backup) } == true
    }

    public func recoveryCode(for backup: NativeAutomaticBackup) async -> NativeBackupRecoveryCode? {
        do {
            return try await service.recoveryCode(for: backup)
        } catch {
            failed = true
            return nil
        }
    }

    private func run(_ work: () async throws -> Void) async -> Bool? {
        guard !busy else { return nil }
        busy = true
        defer { busy = false }
        var worked = true
        do { try await work() } catch { worked = false }
        await load()
        if !worked { failed = true }
        return worked
    }
}
