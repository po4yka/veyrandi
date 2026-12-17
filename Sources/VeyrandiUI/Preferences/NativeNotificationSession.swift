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
        defer { finish() }
        do { status = try await service.read(); failed = false } catch { failed = true }
    }

    public private(set) var requestedEnabled: Bool?
    private var queued: Request?

    @discardableResult
    public func apply(
        enabled: Bool? = nil, time: ReminderTimeOfDay? = nil, zone: String? = nil, language: AppLanguage
    ) async -> Bool {
        guard status != nil, !retiring else { return false }
        let request = Request(enabled: enabled, time: time, zone: zone, language: language)
        if let enabled { requestedEnabled = enabled }
        queued = queued?.updated(by: request) ?? request
        return await drain()
    }

    private func drain() async -> Bool {
        guard !busy, queued != nil else { return true }
        busy = true
        return await run()
    }

    private func run() async -> Bool {
        defer { busy = false; requestedEnabled = nil }
        var saved = true
        while let next = queued, !retiring {
            queued = nil
            saved = await save(next)
            if !saved, let newer = queued { queued = next.updated(by: newer) }
        }
        return saved
    }

    private func save(_ request: Request) async -> Bool {
        guard let status else { return false }
        let accepted = status.preferences
        do {
            let value = try NativeNotificationPreferences(
                dailyLoggingEnabled: request.enabled ?? accepted.dailyLoggingEnabled,
                time: request.time ?? accepted.time, timeZoneID: request.zone ?? accepted.timeZoneID,
                language: request.language, revision: accepted.revision)
            self.status = try await service.apply(value)
            failed = false
            return true
        } catch { failed = true; return false }
    }

    private func finish() {
        guard queued != nil, !retiring else { busy = false; return }
        Task { await run() }
    }

    private struct Request {
        let enabled: Bool?
        let time: ReminderTimeOfDay?
        let zone: String?
        let language: AppLanguage

        func updated(by newer: Request) -> Request {
            Request(
                enabled: newer.enabled ?? enabled, time: newer.time ?? time, zone: newer.zone ?? zone,
                language: newer.language)
        }
    }

    public func requestPermission() async {
        guard status != nil, !busy, !retiring else { return }
        busy = true
        defer { finish() }
        do { status = try await service.requestPermission(); failed = false } catch { failed = true }
    }

    public func reconcile() async {
        guard status != nil, !busy, !retiring else { return }
        busy = true
        defer { finish() }
        do { status = try await service.reconcile(); failed = false } catch { failed = true }
    }

    public func followDeviceTimeZone(_ current: String, previous: String) async -> Bool {
        guard status != nil, !busy, !retiring else { return false }
        busy = true
        defer { finish() }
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
        queued = nil
        requestedEnabled = nil
        defer { retiring = false }
        do {
            try await service.retire()
            failed = false
            return true
        } catch { failed = true; return false }
    }
}
