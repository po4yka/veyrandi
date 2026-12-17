import AppKit
import Foundation
import Testing

@MainActor
struct MacBookGuardTests {
    final class Count {
        var closes = 0
    }

    @Test func screenLockClosesTheBook() {
        let count = Count()
        let lock = NotificationCenter()
        let session = NotificationCenter()
        let bookGuard = MacBookGuard(idleTime: { 0 }, close: { count.closes += 1 })
        bookGuard.watch(lock: lock, session: session)
        lock.post(name: NSApplication.didResignActiveNotification, object: nil)
        #expect(count.closes == 0)
        lock.post(name: MacBookGuard.screenLocked, object: nil)
        #expect(count.closes == 1)
    }

    @Test func aUserSwitchClosesTheBook() {
        let count = Count()
        let session = NotificationCenter()
        let bookGuard = MacBookGuard(idleTime: { 0 }, close: { count.closes += 1 })
        bookGuard.watch(lock: NotificationCenter(), session: session)
        session.post(name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        #expect(count.closes == 1)
    }

    @Test func fifteenIdleMinutesCloseTheBook() {
        let count = Count()
        var idle: TimeInterval = 14 * 60 + 59
        let bookGuard = MacBookGuard(idleTime: { idle }, close: { count.closes += 1 })
        bookGuard.check()
        #expect(count.closes == 0)
        idle = 15 * 60
        bookGuard.check()
        #expect(count.closes == 1)
    }

    @Test func timeAsleepCountsAsIdleTime() {
        let count = Count()
        let session = NotificationCenter()
        var now = Date(timeIntervalSinceReferenceDate: 0)
        var idle: TimeInterval = 60
        let bookGuard = MacBookGuard(idleTime: { idle }, now: { now }, close: { count.closes += 1 })
        bookGuard.watch(lock: NotificationCenter(), session: session)
        session.post(name: NSWorkspace.willSleepNotification, object: nil)
        now += 60 * 60
        idle = 0
        session.post(name: NSWorkspace.didWakeNotification, object: nil)
        #expect(count.closes == 1)
    }

    @Test func aShortSleepDoesNotCloseTheBook() {
        let count = Count()
        let session = NotificationCenter()
        var now = Date(timeIntervalSinceReferenceDate: 0)
        var idle: TimeInterval = 5 * 60
        let bookGuard = MacBookGuard(idleTime: { idle }, now: { now }, close: { count.closes += 1 })
        bookGuard.watch(lock: NotificationCenter(), session: session)
        session.post(name: NSWorkspace.willSleepNotification, object: nil)
        now += 9 * 60 + 59
        idle = 0
        session.post(name: NSWorkspace.didWakeNotification, object: nil)
        #expect(count.closes == 0)
        session.post(name: NSWorkspace.willSleepNotification, object: nil)
        now += 15 * 60 - 1
        session.post(name: NSWorkspace.didWakeNotification, object: nil)
        #expect(count.closes == 0)
    }

    @Test func anotherActiveAppDoesNotCloseTheBook() {
        let count = Count()
        let center = NotificationCenter()
        let bookGuard = MacBookGuard(idleTime: { 60 }, close: { count.closes += 1 })
        bookGuard.watch(lock: center, session: center)
        center.post(name: NSApplication.willResignActiveNotification, object: nil)
        center.post(name: NSApplication.didResignActiveNotification, object: nil)
        bookGuard.check()
        #expect(count.closes == 0)
    }

    @Test func theGuardHidesTheBookInTheSetting() throws {
        let suite = "MacBookGuardTests." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let lock = NotificationCenter()
        let bookGuard = MacBookGuard.hidingBook(
            key: "macBookHidden", defaults: defaults, lock: lock, session: NotificationCenter())
        #expect(defaults.bool(forKey: "macBookHidden") == false)
        lock.post(name: MacBookGuard.screenLocked, object: nil)
        #expect(defaults.bool(forKey: "macBookHidden"))
        _ = bookGuard
    }
}
