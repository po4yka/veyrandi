public import Foundation

/// The person's choice and the last results. Off by default.
public struct NativeAutomaticBackupSettings: Hashable, Sendable, Codable {
    public var enabled: Bool
    public var lastBackup: Date?
    public var lastFailure: Date?
    public init(enabled: Bool = false, lastBackup: Date? = nil, lastFailure: Date? = nil) {
        self.enabled = enabled; self.lastBackup = lastBackup; self.lastFailure = lastFailure
    }
}

/// One encrypted backup file that the app made on this device.
public struct NativeAutomaticBackup: Hashable, Sendable, Identifiable {
    public let id: UUID
    public let createdAt: Date
    public let url: URL
    public init(id: UUID, createdAt: Date, url: URL) { self.id = id; self.createdAt = createdAt; self.url = url }
}

/// Backup files and their codes on this device only. The code never leaves the device-only Keychain, so a backup
/// opens only on this device.
public protocol NativeAutomaticBackupStore: Sendable {
    func settings() async throws -> NativeAutomaticBackupSettings
    func save(_ settings: NativeAutomaticBackupSettings) async throws
    /// Newest first.
    func backups() async throws -> [NativeAutomaticBackup]
    func keep(_ backup: NativeProtectedBackup, at instant: Date) async throws -> NativeAutomaticBackup
    func recoveryCode(for id: UUID) async throws -> NativeBackupRecoveryCode?
    func remove(_ id: UUID) async throws
}

/// A nightly backup at 03:00 local time. The system can run the task later; a late run still counts for that night.
public enum NativeAutomaticBackupSchedule {
    public static let hour = 3

    /// Due when no backup was made since the latest 03:00 at or before `instant`.
    public static func isDue(at instant: Date, last: Date?, calendar: Calendar) -> Bool {
        guard let boundary = latestRun(atOrBefore: instant, calendar: calendar) else { return false }
        guard let last else { return true }
        return last < boundary
    }

    /// The first 03:00 after `instant`.
    public static func nextRun(after instant: Date, calendar: Calendar) -> Date {
        calendar.nextDate(
            after: instant, matching: DateComponents(hour: hour, minute: 0, second: 0), matchingPolicy: .nextTime)
            ?? instant.addingTimeInterval(24 * 60 * 60)
    }

    private static func latestRun(atOrBefore instant: Date, calendar: Calendar) -> Date? {
        let today = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: instant)
        guard let today else { return nil }
        return today <= instant ? today : calendar.date(byAdding: .day, value: -1, to: today)
    }
}

public actor NativeAutomaticBackupService {
    public static let kept = 7
    private let store: any NativeAutomaticBackupStore
    private let seal: @Sendable (Date) async throws -> NativeProtectedBackup
    /// The due run in flight. The night task and the launch check can come together; the second one waits.
    private var dueRun: Task<Bool, any Error>?

    /// `seal` captures every book of this device and encrypts it with a new code.
    public init(
        store: any NativeAutomaticBackupStore, seal: @escaping @Sendable (Date) async throws -> NativeProtectedBackup
    ) {
        self.store = store; self.seal = seal
    }

    public func settings() async throws -> NativeAutomaticBackupSettings { try await store.settings() }
    public func backups() async throws -> [NativeAutomaticBackup] { try await store.backups() }
    /// Read only to restore that backup on this device.
    public func recoveryCode(for backup: NativeAutomaticBackup) async throws -> NativeBackupRecoveryCode? {
        try await store.recoveryCode(for: backup.id)
    }

    public func setEnabled(_ enabled: Bool) async throws {
        var value = try await store.settings()
        value.enabled = enabled
        try await store.save(value)
    }

    /// Makes the nightly backup when the switch is on and the backup of this night is missing.
    public func runIfDue(at instant: Date, calendar: Calendar) async throws -> Bool {
        if let dueRun {
            // The run in flight makes the backup of this night, so this call makes none.
            _ = try? await dueRun.value
            return false
        }
        let run = Task { try await self.backUpIfDue(at: instant, calendar: calendar) }
        dueRun = run
        defer { dueRun = nil }
        // The system can end the night task; the capture then stops too.
        return try await withTaskCancellationHandler {
            try await run.value
        } onCancel: {
            run.cancel()
        }
    }

    private func backUpIfDue(at instant: Date, calendar: Calendar) async throws -> Bool {
        let value = try await store.settings()
        guard value.enabled,
            NativeAutomaticBackupSchedule.isDue(at: instant, last: value.lastBackup, calendar: calendar)
        else { return false }
        _ = try await backUpNow(at: instant)
        return true
    }

    /// A failure keeps every earlier backup and records the time of the failure.
    /// The settings are read after the capture, so a switch change made during the capture stays.
    public func backUpNow(at instant: Date) async throws -> NativeAutomaticBackup {
        let made: NativeAutomaticBackup
        do {
            made = try await store.keep(try await seal(instant), at: instant)
        } catch {
            if var value = try? await store.settings() {
                value.lastFailure = instant
                try? await store.save(value)
            }
            throw error
        }
        // The backup is kept, so a settings file that cannot be read or written now does not turn it into a failure.
        if var value = try? await store.settings() {
            value.lastBackup = instant
            value.lastFailure = nil
            try? await store.save(value)
        }
        // The new backup always stays, also when the device clock moved back and its time is the oldest.
        let earlier = try await store.backups().filter { $0.id != made.id }
        for old in earlier.dropFirst(Self.kept - 1) { try await store.remove(old.id) }
        return made
    }
}
