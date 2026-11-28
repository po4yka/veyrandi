import Foundation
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

    public init(service: NativeAutomaticBackupService) { self.service = service }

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
        do { _ = try await service.runIfDue(at: Date(), calendar: .current) } catch {
            NativeFailureLog.record("Run due automatic backup", error)
            backupFailed = true
        }
        busy = false
        await load()
    }

    public func backUpNow() async {
        if let worked = await run({ _ = try await service.backUpNow(at: Date()) }) { backupFailed = !worked }
    }

    public func remove(_ backup: NativeAutomaticBackup) async -> Bool {
        await run { try await service.remove(backup) } == true
    }

    public func recoveryCode(for backup: NativeAutomaticBackup) async -> NativeBackupRecoveryCode? {
        do { return try await service.recoveryCode(for: backup) } catch {
            NativeFailureLog.record("Read automatic backup recovery code", error)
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
