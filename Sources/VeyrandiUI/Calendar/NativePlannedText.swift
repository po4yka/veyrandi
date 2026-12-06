#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    enum NativePlannedSum {
        case dated
        case hours(ExactRational?)
    }

    struct NativePlannedText {
        let locale: Locale
        let hidden: Bool
        var figures: FigureRenderer?
        var today: FinancialDate?

        private var localizer: Localizer { Localizer(locale: locale) }
        private var payment: NativeRepeatingPaymentText { .init(locale: locale, hidden: hidden) }

        func name(_ item: NativePlannedItem) -> String {
            switch item.source {
            case .payment: payment.name(item.name)
            case .subscription: hidden ? localizer("Subscription") : item.name
            }
        }

        private func time(_ amount: Money, on date: FinancialDate, estimated: Bool = false) -> (
            shown: String, spoken: String
        )? {
            today.flatMap { figures?.text(amount, on: min(date, $0), as: .cost, estimated: estimated) }
        }

        private func amountPair(_ item: NativePlannedItem) -> (shown: String, spoken: String) {
            guard let amount = item.amount else { return (localizer("No price"), localizer("No price")) }
            if let time = time(amount, on: item.date, estimated: item.isEstimate) { return time }
            let money = payment.money(amount, estimated: item.isEstimate)
            guard !hidden else { return (money, money) }
            return (money, OverviewPresentation.spoken(amount, estimated: item.isEstimate, locale: locale))
        }

        func amount(_ item: NativePlannedItem) -> String { amountPair(item).shown }

        func detail(_ item: NativePlannedItem, today: FinancialDate) -> String? {
            guard let status = item.status else {
                return localizer(item.isHandled(asOf: today) ? "Handled" : "Renews")
            }
            if status == .planned { return hidden ? nil : item.category }
            return payment.status(status)
        }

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
            if !hidden || item.amount == nil { parts.append(amountPair(item).spoken) }
            return parts.joined(separator: ", ")
        }

        func total(_ day: NativePlannedDay, sum: NativePlannedSum = .dated) -> String? {
            totalPair(day, sum: sum)?.shown
        }

        func spokenTotal(_ day: NativePlannedDay, sum: NativePlannedSum = .dated) -> String? {
            totalPair(day, sum: sum)?.spoken
        }

        private func totalPair(_ day: NativePlannedDay, sum: NativePlannedSum) -> (shown: String, spoken: String)? {
            guard !hidden else { return nil }
            let gap = day.hasGap ? [localizer("No price")] : []
            var shown = day.totals.map { payment.money($0) }
            var spoken = shown
            if !day.totals.isEmpty {
                let times = timeTotals(day, sum: sum)
                shown = times?.map(\.shown) ?? shown
                spoken = times?.map(\.spoken) ?? spoken
            }
            let amounts = (shown + gap, spoken + gap)
            return amounts.0.isEmpty ? nil : (amounts.0.joined(separator: " · "), amounts.1.joined(separator: " · "))
        }

        private func timeTotals(
            _ day: NativePlannedDay, sum: NativePlannedSum
        ) -> [(shown: String, spoken: String)]? {
            switch sum {
            case .hours(let hours):
                let money = FigureEntry.sign(of: day.totals.map { ExactRational($0.amount) })
                return figures?.text(FigureEntry(hours: hours, money: money, as: .cost)).map { [$0] }
            case .dated:
                guard let today else { return nil }
                return figures?.texts(day.totals.map { FigureEntry($0, on: min(day.date, today), as: .cost) })
            }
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

        func tileLabel(_ day: NativePlannedDay, today: FinancialDate) -> String {
            var parts = [date(day.date)]
            if day.date == today { parts.append(localizer("Today")) }
            if day.items.isEmpty {
                parts.append(localizer(day.date < today ? "past day" : "nothing planned"))
            } else {
                parts.append(localizer("\(day.items.count) planned items"))
                if let total = totalPair(day, sum: .dated)?.spoken { parts.append(total) }
            }
            return parts.joined(separator: ", ")
        }

        func figure(_ day: NativePlannedDay, sum: NativePlannedSum = .dated) -> String {
            let count = localizer("\(day.items.count) planned items")
            guard let total = total(day, sum: sum) else { return count }
            return "\(total) · \(count)"
        }
    }
#endif
