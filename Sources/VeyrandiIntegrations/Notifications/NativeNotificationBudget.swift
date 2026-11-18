import Foundation
import UserNotifications

/// One budget for the pending local notifications of the app. The system keeps at most 64 pending requests for an
/// app and drops the others without an error, so each center schedules no more than its share and the shares add up
/// to the limit. The centers are in order of importance: the daily logging reminder is one repeating request, a
/// budget warning fires at once, a due reminder protects a payment, a purchase reminder protects a return window,
/// and a warranty reminder has the longest notice. Each center keeps the requests that fire first; a later
/// replacement schedules the next ones.
///
/// The three centers that schedule ahead lend their unused shares to each other. The shares of the daily logging
/// reminder and of the budget warnings are never lent, because those centers add a request without a replacement.
/// Runs bodies one after another for the whole process. A center that replaces its requests removes them, reads the
/// pending requests of the others and adds; two centers that did this together could borrow the same free requests.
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

        /// The part of an unused share that stays with its owner, so the owner can grow before the borrower gives
        /// the rest back at its next replacement.
        var reserve: Int { share / 4 }
    }

    /// The centers that lend and borrow, in order of importance.
    static let lending: [Center] = [.upcomingDue, .purchase, .warranty]

    /// How many requests `center` can schedule now. `pending` holds the pending requests of the other lending
    /// centers. A center always can use what the others leave of its share. It borrows only when no center of
    /// higher importance is at its share, because that center can need the same requests. From each other center it
    /// leaves what that center holds and, below the share, the reserve. The total never passes the limit: the
    /// result and the pending requests of the others add up to no more than the lending shares.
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

    /// The requests of a center that fire first, up to its allowance. Requests with the same fire date keep their
    /// order.
    static func kept<Request>(
        _ requests: [Request], for center: Center, pending: [Center: Int] = [:], fireDate: (Request) -> Date
    ) -> [Request] {
        let nearest = requests.enumerated().sorted { first, second in
            let (firstDate, secondDate) = (fireDate(first.element), fireDate(second.element))
            return firstDate == secondDate ? first.offset < second.offset : firstDate < secondDate
        }
        return nearest.prefix(allowance(for: center, pending: pending)).map(\.element)
    }

    /// The pending requests of each lending center, by the identifiers of the requests.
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

    /// The pending requests that the system holds now. A center reads them after it removed its own requests; its
    /// own entry is not used.
    static func pending(dueNamespace: UUID? = nil) async -> [Center: Int] {
        held(
            await UNUserNotificationCenter.current().pendingNotificationRequests().map(\.identifier),
            dueNamespace: dueNamespace)
    }
}
