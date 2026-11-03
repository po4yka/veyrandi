import Foundation
public import VeyrandiCore

/// A system reminder of a purchase decision. The text is generic, so a locked device shows no name or amount.
public struct NativePurchaseReminderRequest: Hashable, Sendable {
    public enum Kind: String, Hashable, Sendable { case review, returnWindow }

    /// Letters, digits, ".", and "-" only, unique for each record and kind.
    public let id: String
    public let day: FinancialDate
    public let kind: Kind
}

/// Delivers purchase reminders: it replaces every reminder it owns. Without permission it schedules nothing.
public protocol NativePurchaseReminderScheduler: Sendable {
    /// Returns false when nothing was scheduled, for example without notification permission, so a later call
    /// tries again.
    @discardableResult
    func replace(_ requests: [NativePurchaseReminderRequest]) async -> Bool
}

public enum NativePurchaseReminders {
    /// The reminders from today on: a "Was it worth it?" question on its review day, and a return window two days
    /// before it closes. A reminder day that has passed is not planned.
    public static func requests(
        ledger: LedgerBook, book: NativePurchaseBook, today: FinancialDate
    ) throws -> [NativePurchaseReminderRequest] {
        let reviews = try NativePurchaseReviews.eligible(ledger: ledger, book: book).filter {
            $0.reviewOn >= today && book.review(for: $0.event).answer == nil
        }.map {
            NativePurchaseReminderRequest(
                id: "review.\($0.event.rawValue.uuidString.lowercased())", day: $0.reviewOn, kind: .review)
        }
        let returns = try NativePurchaseReviews.returnReminders(ledger: ledger, book: book, today: today).filter {
            $0.remindOn >= today
        }.map {
            NativePurchaseReminderRequest(
                id: "return.\($0.event.rawValue.uuidString.lowercased())", day: $0.remindOn, kind: .returnWindow)
        }
        return (reviews + returns).sorted { ($0.day, $0.id) < ($1.day, $1.id) }
    }

    /// The goal funding that skipped purchases moved and that the book still holds, one total for each currency.
    public static func moved(_ waits: [NativePurchaseWait], ledger: LedgerBook) throws -> [Money] {
        let held = Set(ledger.planning.allocations.filter { $0.metadata.state.hasFinancialEffect }.map(\.id))
        var totals: [String: Money] = [:]
        for wait in waits {
            guard let moved = wait.movedToGoal, held.contains(moved.allocation) else { continue }
            let code = moved.amount.currency.code
            totals[code] = try totals[code].map { try $0.adding(moved.amount) } ?? moved.amount
        }
        return totals.keys.sorted().compactMap { totals[$0] }
    }
}
