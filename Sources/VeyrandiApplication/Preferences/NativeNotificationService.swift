import VeyrandiCore

/// Keeps durable person choices separate from actual OS authorization and pending transport state.
public actor NativeNotificationService {
    private let store: any NativeNotificationStore
    private let center: any NativeNotificationCenter
    private var working = false
    private var completionWaiters: [CheckedContinuation<Void, Never>] = []
    public private(set) var isRetired = false
    public init(store: any NativeNotificationStore, center: any NativeNotificationCenter) {
        self.store = store
        self.center = center
    }

    public func read() async throws -> NativeNotificationStatus {
        try begin()
        defer { finish() }
        return await inspect(try await store.read())
    }

    public func apply(_ proposed: NativeNotificationPreferences) async throws -> NativeNotificationStatus {
        try begin()
        defer { finish() }
        let accepted = try await store.save(proposed, expectedRevision: proposed.revision)
        return await reconcile(accepted)
    }

    public func requestPermission() async throws -> NativeNotificationStatus {
        try begin()
        defer { finish() }
        let accepted = try await store.read()
        do {
            try Task.checkCancellation()
            _ = try await center.requestAuthorization()
        } catch {
            return .init(preferences: accepted, authorization: .unknown, schedule: .unknown)
        }
        return await reconcile(accepted)
    }

    public func reconcile() async throws -> NativeNotificationStatus {
        try begin()
        defer { finish() }
        return await reconcile(try await store.read())
    }

    /// F-066 recalculates the reminder after a time zone change; the device zone is the default zone. A saved zone
    /// that matched the previous device zone follows the device, so the reminder keeps its local time after travel.
    /// Any other saved zone is an explicit choice and stays.
    public func followDeviceTimeZone(_ current: String, previous: String) async throws -> NativeNotificationStatus {
        try begin()
        defer { finish() }
        let stored = try await store.read()
        guard stored.timeZoneID == previous, previous != current else { return await reconcile(stored) }
        let moved = try NativeNotificationPreferences(
            dailyLoggingEnabled: stored.dailyLoggingEnabled, time: stored.time, timeZoneID: current,
            language: stored.language, revision: stored.revision)
        return await reconcile(try await store.save(moved, expectedRevision: stored.revision))
    }

    public func retire() async throws {
        isRetired = true
        if working {
            await withCheckedContinuation { completionWaiters.append($0) }
        }
        try await center.removeDailyLogging()
    }

    private func finish() {
        working = false
        let waiters = completionWaiters
        completionWaiters.removeAll()
        for waiter in waiters { waiter.resume() }
    }

    private func begin() throws {
        guard !isRetired else { throw DomainValidationError.invalidState("notification service retired") }
        guard !working else { throw DomainValidationError.invalidState("notification operation in progress") }
        try Task.checkCancellation()
        working = true
    }

    private func reconcile(_ accepted: NativeNotificationPreferences) async -> NativeNotificationStatus {
        var authorization = NativeNotificationAuthorization.unknown
        do {
            authorization = try await center.authorization()
            guard try await store.read() == accepted else { return await inspect(try await store.read()) }
            let observed = await inspect(accepted)
            let currentBeforeChange = try await store.read()
            guard currentBeforeChange == accepted else { return await inspect(currentBeforeChange) }
            switch observed.schedule {
            case .pending, .off: return observed
            default: break
            }
            try Task.checkCancellation()
            if accepted.dailyLoggingEnabled && authorization.permitsScheduling {
                try await center.replaceDailyLogging(schedule(accepted))
            } else {
                try await center.removeDailyLogging()
            }
            let current = try await store.read()
            return await inspect(current)
        } catch {
            return .init(preferences: accepted, authorization: authorization, schedule: .unknown)
        }
    }

    private func inspect(_ preferences: NativeNotificationPreferences) async -> NativeNotificationStatus {
        var authorization = NativeNotificationAuthorization.unknown
        do {
            authorization = try await center.authorization()
            let pending = try await center.pendingDailyLogging()
            let state: NativeNotificationScheduleState
            if !preferences.dailyLoggingEnabled {
                state = pending == nil ? .off : .needsReconciliation
            } else if !authorization.permitsScheduling {
                state = .blocked
            } else if pending == (try schedule(preferences)), let pending {
                state = .pending(pending)
            } else {
                state = .needsReconciliation
            }
            return .init(preferences: preferences, authorization: authorization, schedule: state)
        } catch {
            return .init(preferences: preferences, authorization: authorization, schedule: .unknown)
        }
    }

    private func schedule(_ preferences: NativeNotificationPreferences) throws -> NativeDailyLoggingSchedule {
        try .init(time: preferences.time, timeZoneID: preferences.timeZoneID, language: preferences.language)
    }
}
