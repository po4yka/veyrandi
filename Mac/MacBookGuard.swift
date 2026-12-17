import AppKit
import CoreGraphics
import Foundation

@MainActor
final class MacBookGuard {
    static let idleLimit: TimeInterval = 15 * 60
    static let checkInterval: TimeInterval = 30
    static let screenLocked = Notification.Name("com.apple.screenIsLocked")

    private let idleTime: () -> TimeInterval
    private let now: () -> Date
    private let close: () -> Void
    private var observers: [(NotificationCenter, any NSObjectProtocol)] = []
    private var timer: Timer?
    private var lastActive: Date?

    init(
        idleTime: @escaping () -> TimeInterval = MacBookGuard.systemIdleTime,
        now: @escaping () -> Date = Date.init, close: @escaping () -> Void
    ) {
        self.idleTime = idleTime
        self.now = now
        self.close = close
    }

    static func hidingBook(
        key: String, defaults: UserDefaults = .standard,
        lock: NotificationCenter = DistributedNotificationCenter.default(),
        session: NotificationCenter = NSWorkspace.shared.notificationCenter
    ) -> MacBookGuard {
        let bookGuard = MacBookGuard { defaults.set(true, forKey: key) }
        bookGuard.watch(lock: lock, session: session)
        bookGuard.startTimer()
        return bookGuard
    }

    func watch(lock: NotificationCenter, session: NotificationCenter) {
        let sources: [(NotificationCenter, Notification.Name, @MainActor @Sendable (MacBookGuard) -> Void)] = [
            (lock, Self.screenLocked, { $0.close() }),
            (session, NSWorkspace.sessionDidResignActiveNotification, { $0.close() }),
            (session, NSWorkspace.willSleepNotification, { $0.sleep() }),
            (session, NSWorkspace.didWakeNotification, { $0.wake() }),
        ]
        for (center, name, action) in sources {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { if let self { action(self) } }
            }
            observers.append((center, token))
        }
    }

    func sleep() {
        lastActive = now().addingTimeInterval(-idleTime())
    }

    func wake() {
        guard let lastActive else { return }
        self.lastActive = nil
        if now().timeIntervalSince(lastActive) >= Self.idleLimit { close() }
    }

    func check() {
        if idleTime() >= Self.idleLimit { close() }
    }

    private func startTimer() {
        let timer = Timer(timeInterval: Self.checkInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.check() }
        }
        timer.tolerance = 5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    nonisolated static func systemIdleTime() -> TimeInterval {
        guard let any = CGEventType(rawValue: UInt32.max) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: any)
    }
}
