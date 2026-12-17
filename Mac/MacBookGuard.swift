import AppKit
import CoreGraphics
import Foundation

@MainActor
final class MacBookGuard {
    static let idleLimit: TimeInterval = 15 * 60
    static let checkInterval: TimeInterval = 30
    static let screenLocked = Notification.Name("com.apple.screenIsLocked")

    private let idleTime: () -> TimeInterval
    private let close: () -> Void
    private var observers: [(NotificationCenter, any NSObjectProtocol)] = []
    private var timer: Timer?

    init(idleTime: @escaping () -> TimeInterval = MacBookGuard.systemIdleTime, close: @escaping () -> Void) {
        self.idleTime = idleTime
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
        let sources: [(NotificationCenter, Notification.Name)] = [
            (lock, Self.screenLocked),
            (session, NSWorkspace.sessionDidResignActiveNotification),
        ]
        for (center, name) in sources {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.close() }
            }
            observers.append((center, token))
        }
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
