import Foundation
public import Observation
public import VeyrandiApplication

/// The nightly backup of this device as Settings shows it. Off by default.
@MainActor @Observable
public final class NativeAutomaticBackupSession {
    public private(set) var settings = NativeAutomaticBackupSettings()
    public private(set) var backups: [NativeAutomaticBackup] = []
    public private(set) var busy = false
    public private(set) var failed = false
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
        await run { try await service.setEnabled(enabled) }
    }

    /// The app also checks at launch, because the system can skip the night task.
    public func runIfDue() async {
        guard !busy else { return }
        busy = true
        _ = try? await service.runIfDue(at: Date(), calendar: .current)
        busy = false
        await load()
    }

    public func backUpNow() async {
        await run { _ = try await service.backUpNow(at: Date()) }
    }

    /// The code of a backup of this device, for its restore.
    public func recoveryCode(for backup: NativeAutomaticBackup) async -> NativeBackupRecoveryCode? {
        try? await service.recoveryCode(for: backup)
    }

    private func run(_ work: () async throws -> Void) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        var worked = true
        do { try await work() } catch { worked = false }
        await load()
        // The reload shows what is kept; it does not hide that the action failed.
        if !worked { failed = true }
    }
}
