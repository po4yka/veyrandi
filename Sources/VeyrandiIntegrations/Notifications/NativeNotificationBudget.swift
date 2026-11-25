import Foundation
import UserNotifications

actor NativeNotificationGate {
    static let shared = NativeNotificationGate()
    private var busy = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func run<T: Sendable>(_ body: @Sendable () async throws -> T) async rethrows -> T {
        if busy { await withCheckedContinuation { waiters.append($0) } } else { busy = true }
        defer { if waiters.isEmpty { busy = false } else { waiters.removeFirst().resume() } }
        return try await body()
    }
}

enum NativeNotificationBudget {
    static let systemLimit = 64

    enum Center: CaseIterable, Sendable {
        case dailyLogging, budgetWarning, upcomingDue, purchase, warranty

        var share: Int {
            switch self {
            case .dailyLogging: 1
            case .budgetWarning: 7
            case .upcomingDue: 32
            case .purchase: 16
            case .warranty: 8
            }
        }

        var reserve: Int { share / 4 }
    }

    static let lending: [Center] = [.upcomingDue, .purchase, .warranty]

    static func allowance(for center: Center, pending: [Center: Int]) -> Int {
        guard let rank = lending.firstIndex(of: center) else { return center.share }
        let others = lending.filter { $0 != center }
        let left = others.reduce(lending.reduce(0) { $0 + $1.share }) { free, other in
            let held = pending[other, default: 0]
            return free - max(held, min(other.share, held + other.reserve))
        }
        let borrows = lending[..<rank].allSatisfy { pending[$0, default: 0] < $0.share }
        return max(0, borrows ? left : min(center.share, left))
    }

    static func kept<Request>(
        _ requests: [Request], for center: Center, pending: [Center: Int] = [:], fireDate: (Request) -> Date
    ) -> [Request] {
        let nearest = requests.enumerated().sorted { first, second in
            let (firstDate, secondDate) = (fireDate(first.element), fireDate(second.element))
            return firstDate == secondDate ? first.offset < second.offset : firstDate < secondDate
        }
        return nearest.prefix(allowance(for: center, pending: pending)).map(\.element)
    }

    static func held(_ identifiers: [String], dueNamespace: UUID?) -> [Center: Int] {
        var held: [Center: Int] = [:]
        for identifier in identifiers {
            if NativeUpcomingDueNotificationCodec.owns(identifier, namespace: dueNamespace) {
                held[.upcomingDue, default: 0] += 1
            } else if identifier.hasPrefix(UserNotificationsPurchaseReminderCenter.prefix) {
                held[.purchase, default: 0] += 1
            } else if identifier.hasPrefix(UserNotificationsWarrantyReminderCenter.prefix) {
                held[.warranty, default: 0] += 1
            }
        }
        return held
    }

    static func pending(dueNamespace: UUID? = nil) async -> [Center: Int] {
        held(
            await UNUserNotificationCenter.current().pendingNotificationRequests().map(\.identifier),
            dueNamespace: dueNamespace)
    }
}
