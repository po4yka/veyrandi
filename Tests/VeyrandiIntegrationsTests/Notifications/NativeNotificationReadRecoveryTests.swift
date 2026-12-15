import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiIntegrations

@Suite(.timeLimit(.minutes(1)))
struct NativeNotificationReadRecoveryTests {
    @Test func readTimeoutReleasesTheServiceAndExplicitRecheckReadsTheOriginalPendingWithoutCommands() async throws {
        let preferences = try NativeNotificationPreferences(
            dailyLoggingEnabled: true, time: .init(hour: 20, minute: 0), timeZoneID: "UTC")
        let pending = try NativeDailyLoggingSchedule(time: preferences.time, timeZoneID: preferences.timeZoneID)
        let store = ReadRecoveryStore(preferences), callback = NotificationReadCallbackFixture()
        let clock = IntegrationDeadlineFixture()
        let center = ReadRecoveryCenter(callback: callback, clock: clock, pending: pending)
        let service = NativeNotificationService(store: store, center: center)
        let first = Task { try await service.read() }
        await callback.waitForRegistration()
        clock.expire()
        let unknown = try await first.value
        #expect(unknown.preferences == preferences)
        #expect(unknown.authorization == .unknown)
        #expect(unknown.schedule == .unknown)
        callback.complete(99)
        let recovered = try await service.reconcile()
        #expect(recovered.preferences == preferences)
        #expect(recovered.authorization == .authorized)
        #expect(recovered.schedule == .pending(pending))
        #expect(await center.commands == 0)
        #expect(await store.writes == 0)
        #expect(clock.cancellations == 1)
    }
}

private actor ReadRecoveryStore: NativeNotificationStore {
    let preferences: NativeNotificationPreferences
    var writes = 0
    init(_ preferences: NativeNotificationPreferences) { self.preferences = preferences }
    func read() -> NativeNotificationPreferences { preferences }
    func save(
        _ value: NativeNotificationPreferences, expectedRevision: Revision
    ) throws -> NativeNotificationPreferences {
        writes += 1
        throw DomainValidationError.invalidState("Unexpected controlled read-only store write")
    }
}

private actor ReadRecoveryCenter: NativeNotificationCenter {
    let callback: NotificationReadCallbackFixture
    let clock: IntegrationDeadlineFixture
    let pending: NativeDailyLoggingSchedule
    var reads = 0
    var commands = 0
    init(
        callback: NotificationReadCallbackFixture, clock: IntegrationDeadlineFixture,
        pending: NativeDailyLoggingSchedule
    ) {
        self.callback = callback; self.clock = clock; self.pending = pending
    }
    func authorization() async throws -> NativeNotificationAuthorization {
        reads += 1
        if reads == 1 {
            let _: Int = try await NativeNotificationRead.value(deadline: clock.deadline, start: callback.start)
        }
        return try await NativeNotificationRead.value(deadline: IntegrationDeadlineFixture().deadline) {
            $0(.authorized)
        }
    }
    func pendingDailyLogging() async throws -> NativeDailyLoggingSchedule? {
        let observed = pending
        return try await NativeNotificationRead.value(deadline: IntegrationDeadlineFixture().deadline) { $0(observed) }
    }
    func requestAuthorization() -> NativeNotificationAuthorization { commands += 1; return .authorized }
    func replaceDailyLogging(_ schedule: NativeDailyLoggingSchedule) { commands += 1 }
    func removeDailyLogging() { commands += 1 }
}
