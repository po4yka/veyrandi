import Foundation

/// One budget for the pending local notifications of the app. The system keeps at most 64 pending requests for an
/// app and drops the others without an error, so each center schedules no more than its share and the shares add up
/// to the limit. The centers are in order of importance: the daily logging reminder is one repeating request, a
/// budget warning fires at once, a due reminder protects a payment, a purchase reminder protects a return window,
/// and a warranty reminder has the longest notice. Each center keeps the requests that fire first; a later
/// replacement schedules the next ones.
// shortcut: a share that one center does not use is not lent to another center; lend it when a real book reaches
// a share while the total is below the limit.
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
    }

    /// The requests of a center that fire first, up to its share. Requests with the same fire date keep their order.
    static func kept<Request>(
        _ requests: [Request], for center: Center, fireDate: (Request) -> Date
    ) -> [Request] {
        let nearest = requests.enumerated().sorted { first, second in
            let (a, b) = (fireDate(first.element), fireDate(second.element))
            return a == b ? first.offset < second.offset : a < b
        }
        return nearest.prefix(center.share).map(\.element)
    }
}
