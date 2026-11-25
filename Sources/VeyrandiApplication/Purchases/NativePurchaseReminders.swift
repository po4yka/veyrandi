public import Foundation
public import VeyrandiCore

public struct NativePurchaseReminderRequest: Hashable, Sendable {
    public enum Kind: String, Hashable, Sendable { case review, returnWindow, waitEnded }

    public let id: String
    public let day: FinancialDate
    public let kind: Kind
    public let link: SystemSurfaceLink
    public var notBefore: Date?

    public init(id: String, day: FinancialDate, kind: Kind, link: SystemSurfaceLink, notBefore: Date? = nil) {
        self.id = id; self.day = day; self.kind = kind; self.link = link; self.notBefore = notBefore
    }
}

public protocol NativePurchaseReminderScheduler: Sendable {
    @discardableResult
    func replace(_ requests: [NativePurchaseReminderRequest]) async -> Bool
}

public enum NativePurchaseReminders {
    public static let fireHour = 9

    public static func requests(
        ledger: LedgerBook, book: NativePurchaseBook, reportingCurrency: Currency?, rates: [ExchangeRateBasis],
        today: FinancialDate
    ) throws -> [NativePurchaseReminderRequest] {
        let space = ledger.spaceID.rawValue
        let reviews = try NativePurchaseReviews.eligible(
            ledger: ledger, book: book, reportingCurrency: reportingCurrency, rates: rates, today: today
        ).filter {
            $0.reviewOn >= today && book.review(for: $0.event).answer == nil
        }.map {
            NativePurchaseReminderRequest(
                id: "review.\($0.event.rawValue.uuidString.lowercased())", day: $0.reviewOn, kind: .review,
                link: .purchaseReview(spaceID: space, eventID: $0.event.rawValue))
        }
        let returns = try NativePurchaseReviews.returnReminders(ledger: ledger, book: book, today: today).filter {
            $0.remindOn >= today
        }.map {
            NativePurchaseReminderRequest(
                id: "return.\($0.event.rawValue.uuidString.lowercased())", day: $0.remindOn, kind: .returnWindow,
                link: .purchaseReview(spaceID: space, eventID: $0.event.rawValue))
        }
        let ended = try book.waits.filter { $0.outcome == nil }.compactMap { wait -> NativePurchaseReminderRequest? in
            guard let day = try endDay(of: wait), day >= today else { return nil }
            return NativePurchaseReminderRequest(
                id: "wait.\(wait.id.uuidString.lowercased())", day: day, kind: .waitEnded,
                link: .purchaseWait(spaceID: space, waitID: wait.id), notBefore: wait.endsAt)
        }
        return (reviews + returns + ended).sorted { ($0.day, $0.id) < ($1.day, $1.id) }
    }

    static func endDay(of wait: NativePurchaseWait) throws -> FinancialDate? {
        guard let zone = TimeZone(identifier: wait.timeZoneIdentifier),
            let day = try DomainTimeZone.day(of: wait.endsAt, in: wait.timeZoneIdentifier)
        else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let fire = calendar.date(
            from: DateComponents(year: day.year, month: day.month, day: day.day, hour: fireHour))
        return fire.map { wait.endsAt <= $0 } == true ? day : try day.adding(days: 1)
    }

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
