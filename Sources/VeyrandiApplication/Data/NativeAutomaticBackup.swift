public import Foundation

public struct NativeAutomaticBackupSettings: Hashable, Sendable, Codable {
    public var enabled: Bool
    public var lastBackup: Date?
    public var lastFailure: Date?
    public init(enabled: Bool = false, lastBackup: Date? = nil, lastFailure: Date? = nil) {
        self.enabled = enabled; self.lastBackup = lastBackup; self.lastFailure = lastFailure
    }
}

public struct NativeAutomaticBackup: Hashable, Sendable, Identifiable {
    public let id: UUID
    public let createdAt: Date
    public let url: URL
    public init(id: UUID, createdAt: Date, url: URL) { self.id = id; self.createdAt = createdAt; self.url = url }
}

public protocol NativeAutomaticBackupStore: Sendable {
    func settings() async throws -> NativeAutomaticBackupSettings
    func updateSettings(_ update: @Sendable (inout NativeAutomaticBackupSettings) -> Void) async throws
    func backups() async throws -> [NativeAutomaticBackup]
    func keep(_ backup: NativeProtectedBackup, at instant: Date) async throws -> NativeAutomaticBackup
    func recoveryCode(for id: UUID) async throws -> NativeBackupRecoveryCode?
    func remove(_ id: UUID) async throws
}

public enum NativeAutomaticBackupSchedule {
    public static let hour = 3

    public static func isDue(at instant: Date, last: Date?, calendar: Calendar) -> Bool {
        guard let boundary = latestRun(atOrBefore: instant, calendar: calendar) else { return false }
        guard let last else { return true }
        return last < boundary
    }

    public static func nextRun(after instant: Date, calendar: Calendar) -> Date {
        calendar.nextDate(
            after: instant, matching: DateComponents(hour: hour, minute: 0, second: 0), matchingPolicy: .nextTime)
            ?? instant.addingTimeInterval(24 * 60 * 60)
    }

    private static func latestRun(atOrBefore instant: Date, calendar: Calendar) -> Date? {
        let start = calendar.startOfDay(for: instant)
        let today = nextRun(after: start.addingTimeInterval(-1), calendar: calendar)
        guard today > instant else { return today }
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: start) else { return nil }
        return nextRun(after: yesterday.addingTimeInterval(-1), calendar: calendar)
    }
}

public actor NativeAutomaticBackupService {
    public static let kept = 7
    private let store: any NativeAutomaticBackupStore
    private let seal: @Sendable (Date) async throws -> NativeProtectedBackup
    private let copyOutside: @Sendable () async -> Void
    private let keptBefore: @Sendable () async throws -> Date?
    private var dueRun: Task<Bool, any Error>?

    public init(
        store: any NativeAutomaticBackupStore, seal: @escaping @Sendable (Date) async throws -> NativeProtectedBackup,
        copyOutside: @escaping @Sendable () async -> Void = {},
        keptBefore: @escaping @Sendable () async throws -> Date? = { nil }
    ) {
        self.store = store; self.seal = seal; self.copyOutside = copyOutside
        self.keptBefore = keptBefore
    }

    public func settings() async throws -> NativeAutomaticBackupSettings { try await store.settings() }
    public func backups() async throws -> [NativeAutomaticBackup] { try await store.backups() }
    public func recoveryCode(for backup: NativeAutomaticBackup) async throws -> NativeBackupRecoveryCode? {
        try await store.recoveryCode(for: backup.id)
    }

    public func remove(_ backup: NativeAutomaticBackup) async throws {
        let matches = try await store.backups().filter { $0.id == backup.id }
        guard !matches.isEmpty else { return }
        guard matches == [backup] else { throw NativeBackupProtectionError.invalidEnvelope }
        try await store.remove(backup.id)
    }

    public func setEnabled(_ enabled: Bool) async throws {
        try await store.updateSettings { $0.enabled = enabled }
    }

    public func runIfDue(at instant: Date, calendar: Calendar) async throws -> Bool {
        if let dueRun {
            _ = try await dueRun.value
            return false
        }
        let run = Task { try await self.backUpIfDue(at: instant, calendar: calendar) }
        dueRun = run
        defer { dueRun = nil }
        return try await withTaskCancellationHandler {
            try await run.value
        } onCancel: {
            run.cancel()
        }
    }

    private func backUpIfDue(at instant: Date, calendar: Calendar) async throws -> Bool {
        let value = try await store.settings()
        guard value.enabled else { return false }
        let kept = try await store.backups().first?.createdAt
        let last = [value.lastBackup, kept].compactMap { $0 }.max()
        let due = NativeAutomaticBackupSchedule.isDue(at: instant, last: last, calendar: calendar)
        if due { _ = try await backUpNow(at: instant) }
        if !Task.isCancelled { await copyOutside() }
        return due
    }

    public func backUpNow(at instant: Date) async throws -> NativeAutomaticBackup {
        let made: NativeAutomaticBackup
        let boundary: Date
        do {
            boundary = try await keptBefore() ?? .distantPast
            made = try await store.keep(try await seal(instant), at: instant)
        } catch {
            do {
                try await store.updateSettings { $0.lastFailure = max($0.lastFailure ?? instant, instant) }
            } catch {
                NativeFailureLog.record("Automatic backup failure marking", error)
            }
            throw error
        }
        do {
            try await store.updateSettings {
                $0.lastBackup = max($0.lastBackup ?? instant, instant)
                if let failure = $0.lastFailure, failure <= instant { $0.lastFailure = nil }
            }
        } catch {
            NativeFailureLog.record("Automatic backup success marking", error)
        }
        let earlier = try await store.backups().filter { $0.id != made.id && $0.createdAt >= boundary }
        for old in earlier.dropFirst(Self.kept - 1) { try await store.remove(old.id) }
        return made
    }
}
