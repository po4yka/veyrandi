#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativePlannedSum {
        case dated
        case hours(ExactRational?, income: ExactRational? = nil)
    }

    struct NativePlanNumbers {
        let subscriptions: [EntityID<Subscription>: Int]
        let payments: [EntityID<RepeatingPayment>: Int]

        init(_ catalog: PlanningCatalog?) {
            self.init(
                subscriptions: catalog?.subscriptions.map(\.subscription.id) ?? [],
                payments: catalog?.repeatingPayments.map(\.payment.id) ?? [])
        }

        init(subscriptions: [EntityID<Subscription>] = [], payments: [EntityID<RepeatingPayment>] = []) {
            self.subscriptions = Self.numbered(subscriptions)
            self.payments = Self.numbered(payments)
        }

        private static func numbered<T>(_ ids: [EntityID<T>]) -> [EntityID<T>: Int] {
            let ordered = ids.sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }
            return Dictionary(uniqueKeysWithValues: ordered.enumerated().map { ($1, $0 + 1) })
        }

        func subscription(_ id: EntityID<Subscription>, locale: Locale) -> String {
            let localizer = Localizer(locale: locale)
            guard let number = subscriptions[id] else { return localizer("Subscription") }
            return localizer("Subscription \(number)")
        }

        func payment(_ id: EntityID<RepeatingPayment>, locale: Locale) -> String {
            let localizer = Localizer(locale: locale)
            guard let number = payments[id] else { return localizer("Repeating payment") }
            return localizer("Repeating payment \(number)")
        }
    }

    struct NativePlannedText {
        static func pendingCaption(onlyIncome: Bool) -> LocalizedStringKey {
            onlyIncome ? "Planned income is not received yet" : "Planned payments are not paid yet"
        }

        let locale: Locale
        let hidden: Bool
        var figures: FigureRenderer?
        var today: FinancialDate?
        var numbers = NativePlanNumbers()

        private var localizer: Localizer { Localizer(locale: locale) }
        private var payment: NativeRepeatingPaymentText { .init(locale: locale, hidden: hidden) }

        func name(_ item: NativePlannedItem) -> String {
            guard hidden else { return item.name }
            switch item.source {
            case .payment(let id, _): return numbers.payment(id, locale: locale)
            case .subscription(let id): return numbers.subscription(id, locale: locale)
            }
        }

        private func time(_ amount: Money, on date: FinancialDate, estimated: Bool, income: Bool) -> (
            shown: String, spoken: String
        )? {
            today.flatMap {
                figures?.text(amount, on: min(date, $0), as: income ? .income : .cost, estimated: estimated)
            }
        }

        private func amountPair(_ item: NativePlannedItem) -> (shown: String, spoken: String) {
            guard let amount = item.amount else { return (localizer("No price"), localizer("No price")) }
            let income = item.isIncome
            if let time = time(amount, on: item.date, estimated: item.isEstimate, income: income) { return time }
            let money = payment.money(amount, estimated: item.isEstimate, income: income)
            guard !hidden else { return (money, money) }
            return (
                money, OverviewPresentation.spoken(amount, estimated: item.isEstimate, locale: locale, signed: income)
            )
        }

        func amount(_ item: NativePlannedItem) -> String { amountPair(item).shown }

        func detail(_ item: NativePlannedItem, today: FinancialDate) -> String? {
            guard let status = item.status else {
                return localizer(item.isHandled(asOf: today) ? "Handled" : "Renews")
            }
            if status == .planned { return hidden ? nil : item.category }
            return payment.status(status, income: item.isIncome)
        }

        func accessibilityLabel(_ item: NativePlannedItem, today: FinancialDate) -> String {
            var parts = [name(item)]
            if hidden { parts.append(date(item.date)) }
            if !hidden, let category = item.category { parts.append(category) }
            if item.isHandled(asOf: today) {
                parts.append(localizer("Handled"))
            } else if let status = item.status, status != .planned {
                parts.append(payment.status(status, income: item.isIncome))
            } else {
                parts.append(payment.status(.planned, income: item.isIncome))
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

        static func estimated(_ total: Money, in day: NativePlannedDay, income: Bool = false) -> Bool {
            day.items.contains {
                $0.isEstimate && $0.isIncome == income && $0.amount?.currency == total.currency
            }
        }

        private func totalPair(_ day: NativePlannedDay, sum: NativePlannedSum) -> (shown: String, spoken: String)? {
            guard !hidden else { return nil }
            let gap = day.hasGap ? [localizer("No price")] : []
            var shown = day.totals.map { payment.money($0, estimated: Self.estimated($0, in: day)) }
            var spoken = day.totals.map {
                OverviewPresentation.spoken($0, estimated: Self.estimated($0, in: day), locale: locale)
            }
            if !day.totals.isEmpty {
                let times = timeTotals(day, sum: sum)
                shown = times?.map(\.shown) ?? shown
                spoken = times?.map(\.spoken) ?? spoken
            }
            let income = incomeTotals(day, sum: sum)
            let amounts = (shown + income.map(\.shown) + gap, spoken + income.map(\.spoken) + gap)
            return amounts.0.isEmpty ? nil : (amounts.0.joined(separator: " · "), amounts.1.joined(separator: " · "))
        }

        private func incomeTotals(
            _ day: NativePlannedDay, sum: NativePlannedSum
        ) -> [(shown: String, spoken: String)] {
            guard !day.income.isEmpty else { return [] }
            return timeTotals(day, sum: sum, income: true)
                ?? day.income.map { total in
                    let estimated = Self.estimated(total, in: day, income: true)
                    return (
                        payment.money(total, estimated: estimated, income: true),
                        OverviewPresentation.spoken(total, estimated: estimated, locale: locale, signed: true)
                    )
                }
        }

        private func timeTotals(
            _ day: NativePlannedDay, sum: NativePlannedSum, income: Bool = false
        ) -> [(shown: String, spoken: String)]? {
            let totals = income ? day.income : day.totals
            let meaning: NativeFigure.Meaning = income ? .income : .cost
            switch sum {
            case .hours(let cost, let incoming):
                let money = FigureEntry.sign(of: totals.map { ExactRational($0.amount) })
                let estimated = day.items.contains { $0.isEstimate && $0.isIncome == income }
                return figures?.text(
                    FigureEntry(hours: income ? incoming : cost, money: money, as: meaning, estimated: estimated)
                )
                .map { [$0] }
            case .dated:
                guard let today else { return nil }
                return figures?.texts(
                    totals.map {
                        FigureEntry(
                            $0, on: min(day.date, today), as: meaning,
                            estimated: Self.estimated($0, in: day, income: income))
                    })
            }
        }

        func date(_ day: FinancialDate) -> String {
            guard let date = NativeFinancialDay.display(day) else { return localizer("Unavailable") }
            return date.formatted(
                Date.FormatStyle(locale: locale, calendar: locale.calendar, capitalizationContext: .beginningOfSentence)
                    .weekday(.wide).day()
                    .month(.wide))
        }

        func weekday(_ day: FinancialDate) -> String { part(day) { $0.weekday(.abbreviated) } }

        func month(_ day: FinancialDate) -> String { part(day) { $0.month(.abbreviated) } }

        private func part(_ day: FinancialDate, _ field: (Date.FormatStyle) -> Date.FormatStyle) -> String {
            let style = Date.FormatStyle(
                locale: locale, calendar: locale.calendar, capitalizationContext: .beginningOfSentence)
            return NativeFinancialDay.display(day)?.formatted(field(style)) ?? ""
        }

        func shortDate(_ day: FinancialDate) -> String {
            guard let date = NativeFinancialDay.display(day) else { return localizer("Unavailable") }
            return date.formatted(.dateTime.shown(in: locale).day().month(.abbreviated))
        }

        func weekRange(_ week: NativeCalendarWeek) -> String {
            guard let first = week.days.first.flatMap(NativeFinancialDay.display),
                let last = week.days.last.flatMap(NativeFinancialDay.display)
            else { return "" }
            return Date.IntervalFormatStyle(locale: locale, calendar: locale.calendar).day().month(.abbreviated).format(
                first..<last)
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
