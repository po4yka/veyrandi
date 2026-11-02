public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor
@Observable
public final class NativeNotificationSession {
    public private(set) var status: NativeNotificationStatus?
    public private(set) var busy = false
    public private(set) var retiring = false
    public private(set) var failed = false
    private let service: NativeNotificationService
    public init(service: NativeNotificationService) { self.service = service }

    public func load() async {
        guard !busy, !retiring else { return }
        busy = true
        defer { busy = false }
        do { status = try await service.read(); failed = false } catch { failed = true }
    }

    @discardableResult
    public func apply(enabled: Bool, time: ReminderTimeOfDay, zone: String, language: AppLanguage) async -> Bool {
        guard let status, !busy, !retiring else { return false }
        busy = true
        defer { busy = false }
        do {
            let value = try NativeNotificationPreferences(
                dailyLoggingEnabled: enabled, time: time, timeZoneID: zone, language: language,
                revision: status.preferences.revision)
            self.status = try await service.apply(value)
            failed = false
            return true
        } catch { failed = true; return false }
    }

    public func requestPermission() async {
        guard status != nil, !busy, !retiring else { return }
        busy = true
        defer { busy = false }
        do { status = try await service.requestPermission(); failed = false } catch { failed = true }
    }

    public func reconcile() async {
        guard status != nil, !busy, !retiring else { return }
        busy = true
        defer { busy = false }
        do { status = try await service.reconcile(); failed = false } catch { failed = true }
    }

    /// Returns false when the change was not applied, so the caller keeps the previous device zone for a retry.
    public func followDeviceTimeZone(_ current: String, previous: String) async -> Bool {
        guard status != nil, !busy, !retiring else { return false }
        busy = true
        defer { busy = false }
        do {
            status = try await service.followDeviceTimeZone(current, previous: previous)
            failed = false
            return true
        } catch { failed = true; return false }
    }

    @discardableResult
    public func retire() async -> Bool {
        guard !retiring else { return false }
        retiring = true
        defer { retiring = false }
        do {
            try await service.retire()
            failed = false
            return true
        } catch { failed = true; return false }
    }
}
