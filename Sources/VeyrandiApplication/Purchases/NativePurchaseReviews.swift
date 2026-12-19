public import VeyrandiCore

public struct NativeReviewablePurchase: Hashable, Sendable, Identifiable {
    public let event: EntityID<LedgerEvent>
    public let day: FinancialDate
    public let amount: Money
    public let title: String
    public let reviewOn: FinancialDate
    public var id: EntityID<LedgerEvent> { event }
}

public struct NativeReturnReminder: Hashable, Sendable, Identifiable {
    public let event: EntityID<LedgerEvent>
    public let title: String
    public let returnBy: FinancialDate
    public let remindOn: FinancialDate
    public var id: EntityID<LedgerEvent> { event }
}

public enum NativePurchaseReviews {
    public static let reviewAfterDays = 14
    public static let minimumAmount = ExactDecimal(integer: 50)
    public static let returnReminderDays = 2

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

    public static func upcoming(
        ledger: LedgerBook, book: NativePurchaseBook, reportingCurrency: Currency?, rates: [ExchangeRateBasis],
        today: FinancialDate
    ) throws -> [NativeReviewablePurchase] {
        try eligible(
            ledger: ledger, book: book, reportingCurrency: reportingCurrency, rates: rates, today: today
        ).filter {
            $0.reviewOn > today && book.review(for: $0.event).answer == nil
        }
        .sorted { $0.reviewOn < $1.reviewOn }
    }

    public static func isRefunded(_ review: NativePurchaseReview, ledger: LedgerBook) -> Bool {
        review.isRefunded || !ledger.linkedRecords(of: review.event).isEmpty
    }

    public static func reminderPassed(_ reminder: NativeReturnReminder, today: FinancialDate, hour: Int) -> Bool {
        reminder.remindOn < today || (reminder.remindOn == today && hour >= NativePurchaseReminders.fireHour)
    }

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

    public static func setReturnBy(
        _ day: FinancialDate?, for event: LedgerEvent, in book: inout NativePurchaseBook
    ) throws {
        if let day, day < event.dates.financialDate { throw DomainValidationError.invalidValue("return by date") }
        var review = book.review(for: event.id)
        review.returnBy = day
        book.update(review)
    }
}
