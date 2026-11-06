#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// The words of a planned row and a day. Hidden mode keeps the schedule and removes names and amounts.
    struct NativePlannedText {
        let locale: Locale
        let hidden: Bool

        private var localizer: Localizer { Localizer(locale: locale) }
        private var payment: NativeRepeatingPaymentText { .init(locale: locale, hidden: hidden) }

        func name(_ item: NativePlannedItem) -> String {
            switch item.source {
            case .payment: payment.name(item.name)
            case .subscription: hidden ? localizer("Subscription") : item.name
            }
        }

        func amount(_ item: NativePlannedItem) -> String {
            guard let amount = item.amount else { return localizer("No price") }
            return item.isEstimate ? payment.estimate(amount) : payment.money(amount)
        }

        /// A planned row shows its category only, because the caption above the list says it is not paid.
        func detail(_ item: NativePlannedItem, today: FinancialDate) -> String? {
            guard let status = item.status else {
                return localizer(item.isHandled(asOf: today) ? "Handled" : "Renews")
            }
            if status == .planned { return hidden ? nil : item.category }
            return payment.status(status)
        }

        /// Name, category, state, amount. Hidden mode reads the state of the schedule and nothing else.
        func accessibilityLabel(_ item: NativePlannedItem, today: FinancialDate) -> String {
            var parts = [name(item)]
            if !hidden, let category = item.category { parts.append(category) }
            if item.isHandled(asOf: today) {
                parts.append(localizer("Handled"))
            } else if let status = item.status, status != .planned {
                parts.append(payment.status(status))
            } else {
                parts.append(localizer("Planned, not paid"))
            }
            if !hidden || item.amount == nil { parts.append(amount(item)) }
            return parts.joined(separator: ", ")
        }

        /// The sum of each currency, and a word when a price is missing. `nil` in hidden mode.
        func total(_ day: NativePlannedDay) -> String? {
            guard !hidden else { return nil }
            let amounts = day.totals.map { payment.money($0) } + (day.hasGap ? [localizer("No price")] : [])
            return amounts.isEmpty ? nil : amounts.joined(separator: " · ")
        }

        func date(_ day: FinancialDate) -> String {
            guard let date = NativeFinancialDay.display(day) else { return localizer("Unavailable") }
            return date.formatted(.dateTime.locale(locale).weekday(.wide).day().month(.wide))
        }

        func shortDate(_ day: FinancialDate) -> String {
            guard let date = NativeFinancialDay.display(day) else { return localizer("Unavailable") }
            return date.formatted(.dateTime.locale(locale).day().month(.abbreviated))
        }

        func weekRange(_ week: NativeCalendarWeek) -> String {
            guard let first = week.days.first.flatMap(NativeFinancialDay.display),
                let last = week.days.last.flatMap(NativeFinancialDay.display)
            else { return "" }
            return Date.IntervalFormatStyle(locale: locale).day().month(.abbreviated).format(first..<last)
        }

        /// The date, Today, then the count and total of the day, or that it holds nothing.
        func tileLabel(_ day: NativePlannedDay, today: FinancialDate) -> String {
            var parts = [date(day.date)]
            if day.date == today { parts.append(localizer("Today")) }
            if day.items.isEmpty {
                parts.append(localizer(day.date < today ? "past day" : "nothing planned"))
            } else {
                parts.append(localizer("\(day.items.count) planned items"))
                if let total = total(day) { parts.append(total) }
            }
            return parts.joined(separator: ", ")
        }

        /// "Sum · count" of a figure. Hidden mode keeps the count.
        func figure(_ items: [NativePlannedItem], on date: FinancialDate) -> String {
            let count = localizer("\(items.count) planned items")
            guard let day = try? NativePlannedDay(date: date, items: items), let total = total(day) else {
                return count
            }
            return "\(total) · \(count)"
        }
    }
#endif
