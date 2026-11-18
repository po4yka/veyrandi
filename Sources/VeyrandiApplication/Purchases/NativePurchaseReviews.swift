public import VeyrandiCore

/// An expense that can get a "Worth it?" review.
public struct NativeReviewablePurchase: Hashable, Sendable, Identifiable {
    public let event: EntityID<LedgerEvent>
    public let day: FinancialDate
    public let amount: Money
    public let title: String
    /// The day of the review question: 14 days after the financial date.
    public let reviewOn: FinancialDate
    public var id: EntityID<LedgerEvent> { event }
}

/// A return window that is still open, with its reminder day.
public struct NativeReturnReminder: Hashable, Sendable, Identifiable {
    public let event: EntityID<LedgerEvent>
    public let title: String
    public let returnBy: FinancialDate
    public let remindOn: FinancialDate
    public var id: EntityID<LedgerEvent> { event }
}

/// Purchase reviews and return windows (F-263).
public enum NativePurchaseReviews {
    public static let reviewAfterDays = 14
    /// A record of a selected category qualifies at or above this amount of the reporting currency; a record linked
    /// to a wait at any amount.
    public static let minimumAmount = ExactDecimal(integer: 50)
    public static let returnReminderDays = 2

    /// The minimum is an amount of the reporting currency, so the raw number of another currency does not decide:
    /// an expense in another currency compares at the rate of today, rounded as other converted money. With no rate
    /// the expense qualifies, so a review is never skipped silently. With no reporting currency the amount compares
    /// in its own currency.
    static func reachesMinimum(
        _ amount: Money, reportingCurrency: Currency?, rates: [ExchangeRateBasis], today: FinancialDate
    ) throws -> Bool {
        guard let reportingCurrency, reportingCurrency != amount.currency else {
            return amount.amount >= minimumAmount
        }
        let converted = try NativeCurrencyConverter.convert(
            amount, to: reportingCurrency, rates: rates, today: today)
        return converted.map { $0.converted.amount >= minimumAmount } ?? true
    }

    /// Every active expense record that a review can cover, newest first.
    public static func eligible(
        ledger: LedgerBook, book: NativePurchaseBook, reportingCurrency: Currency?, rates: [ExchangeRateBasis],
        today: FinancialDate
    ) throws -> [NativeReviewablePurchase] {
        let linked = Set(
            book.waits.compactMap { wait -> EntityID<LedgerEvent>? in
                if case .bought(let event) = wait.outcome { return event }
                return nil
            })
        let payees = Dictionary(
            ledger.catalog.counterparties.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        var result: [NativeReviewablePurchase] = []
        for event in ledger.events where event.metadata.state.isActive {
            guard let expense = event.components.first(where: { $0.purpose == .expense }) else { continue }
            let category = event.content.classifications.first { $0.component.id == expense.id }?.category?.id
            let selected = category.map { book.settings.reviewCategories.contains($0) } ?? false
            guard
                try linked.contains(event.id)
                    || (selected
                        && reachesMinimum(
                            expense.amount, reportingCurrency: reportingCurrency, rates: rates, today: today))
            else { continue }
            let title =
                expense.counterparty.flatMap { payees[$0.id] } ?? event.content.annotations.note ?? ""
            result.append(
                .init(
                    event: event.id, day: event.dates.financialDate, amount: expense.amount, title: title,
                    reviewOn: try event.dates.financialDate.adding(days: reviewAfterDays)))
        }
        return result.sorted { $0.day > $1.day }
    }

    /// Eligible records whose review day has come and that have no answer yet.
    public static func due(
        ledger: LedgerBook, book: NativePurchaseBook, reportingCurrency: Currency?, rates: [ExchangeRateBasis],
        today: FinancialDate
    ) throws -> [NativeReviewablePurchase] {
        try eligible(
            ledger: ledger, book: book, reportingCurrency: reportingCurrency, rates: rates, today: today
        ).filter {
            $0.reviewOn <= today && book.review(for: $0.event).answer == nil
        }
    }

    /// True when the person marked the purchase refunded, or the ledger holds a refund of it: one recorded from the
    /// review or from the record page.
    public static func isRefunded(_ review: NativePurchaseReview, ledger: LedgerBook) -> Bool {
        review.isRefunded || !ledger.linkedRecords(of: review.event).isEmpty
    }

    /// True when the reminder of a return window can no longer fire: its day is before today, or it is today at or
    /// after the fire hour. The window stays listed with that fact, and no late notification is sent.
    public static func reminderPassed(_ reminder: NativeReturnReminder, today: FinancialDate, hour: Int) -> Bool {
        reminder.remindOn < today || (reminder.remindOn == today && hour >= NativePurchaseReminders.fireHour)
    }

    /// Open return windows of active records that are not refunded, with the reminder two days before.
    public static func returnReminders(
        ledger: LedgerBook, book: NativePurchaseBook, today: FinancialDate
    ) throws -> [NativeReturnReminder] {
        let active = Dictionary(
            ledger.events.filter { $0.metadata.state.isActive }.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first })
        return try book.reviews.compactMap { review -> NativeReturnReminder? in
            guard let returnBy = review.returnBy, !isRefunded(review, ledger: ledger), returnBy >= today,
                let event = active[review.event]
            else { return nil }
            return .init(
                event: review.event, title: event.content.annotations.note ?? "", returnBy: returnBy,
                remindOn: try returnBy.adding(days: -returnReminderDays))
        }
        .sorted { $0.returnBy < $1.returnBy }
    }

    /// A return-by date before the purchase is refused.
    public static func setReturnBy(
        _ day: FinancialDate?, for event: LedgerEvent, in book: inout NativePurchaseBook
    ) throws {
        if let day, day < event.dates.financialDate { throw DomainValidationError.invalidValue("return by date") }
        var review = book.review(for: event.id)
        review.returnBy = day
        book.update(review)
    }
}
