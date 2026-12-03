import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import Veyrandi
@testable import VeyrandiIntegrations

@MainActor
@Suite("System surface publisher", .serialized)
final class SystemSurfacePublisherTests {
    private final class Reloads: Sendable {
        private let count = Mutex(0)
        var value: Int { count.withLock { $0 } }
        func record() { count.withLock { $0 += 1 } }
    }

    private let namespace = UUID()
    private let reloads = Reloads()
    private let list: NativeNotificationListFake
    private let owned: String
    private let other = "dev.po4yka.veyrandi.due.2026-12-07"

    init() {
        SystemSurfaceSnapshotWriter.invalidate(reload: {})
        owned = UserNotificationsLifeTimeReminderCenter.prefix(namespace: namespace)
        list = NativeNotificationListFake(
            pending: [owned + "2026-12-07", owned + "2026-12-14", other], delivered: [owned + "2026-11-30", other])
    }

    deinit {
        SystemSurfaceSnapshotWriter.invalidate(reload: {})
    }

    private func publisher() -> SystemSurfacePublisher {
        let reloads = self.reloads
        return SystemSurfacePublisher(namespace: namespace, lifeTimeNotifications: list, reload: { reloads.record() })
    }

    private func publication(
        widget: Bool, reminder: Bool, amountsHidden: Bool = false, appLocked: Bool = false
    ) throws -> SystemSurfacePublication {
        let day = try FinancialDate(year: 2026, month: 12, day: 3)
        let source = SystemSurfaceLifeTimeSource(
            days: 18_000, counted: day, time: nil, widget: widget,
            reminder: reminder ? .init(weekday: 2, hour: 9, minute: 30) : nil)
        return .unavailable(
            .noSpace,
            .init(
                appLocked: appLocked, day: day, timeZone: .gmt, now: .now, localeIdentifier: "en",
                amountsHidden: amountsHidden, keepsCatalog: true, palette: .slate, lifeTime: source))
    }

    private func publish(_ publication: SystemSurfacePublication, with publisher: SystemSurfacePublisher) async {
        publisher.publish(publication, preferences: .init(), locale: Locale(identifier: "en"))
        await publisher.task?.value
    }

    @Test func theWidgetStaysWhenTheReminderIsOffAndOwnedRemindersAreRemoved() async throws {
        let publisher = publisher()
        await publish(try publication(widget: true, reminder: false), with: publisher)
        let snapshot = try #require(SystemSurfaceSnapshotReader.read(), "The publisher writes the widget snapshot.")
        #expect(snapshot.lifeTime?.days == 18_000)
        #expect(reloads.value >= 1, "A written snapshot requests a timeline reload.")
        #expect(list.pending == [other])
        #expect(list.delivered == [other])
    }

    @Test(arguments: [(true, false), (false, true)])
    func aProtectionWithholdsTheWidgetValuesAndRemovesOwnedReminders(amountsHidden: Bool, appLocked: Bool)
        async throws
    {
        let publisher = publisher()
        await publish(
            try publication(widget: true, reminder: true, amountsHidden: amountsHidden, appLocked: appLocked),
            with: publisher)
        let snapshot = try #require(SystemSurfaceSnapshotReader.read())
        #expect(snapshot.lifeTime == nil)
        #expect(snapshot.amountsHidden == amountsHidden)
        #expect((snapshot.state == .locked) == appLocked)
        #expect(reloads.value >= 1)
        #expect(list.pending == [other])
        #expect(list.delivered == [other])
    }

    @Test func invalidateRemovesTheSnapshotRequestsAReloadAndRemovesOwnedReminders() async throws {
        let publisher = publisher()
        await publish(try publication(widget: true, reminder: false), with: publisher)
        #expect(SystemSurfaceSnapshotReader.read() != nil)
        let before = reloads.value
        list.add(pending: owned + "2026-12-21", delivered: owned + "2026-12-01")
        publisher.invalidate()
        await publisher.task?.value
        #expect(SystemSurfaceSnapshotReader.read() == nil, "Revocation clears the published values.")
        #expect(reloads.value > before, "Revocation requests a timeline reload.")
        #expect(list.pending == [other])
        #expect(list.delivered == [other])
    }
}
