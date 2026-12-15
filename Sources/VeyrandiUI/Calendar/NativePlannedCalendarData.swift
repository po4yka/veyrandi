#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePlannedCalendarData: Sendable {
        let today: FinancialDate
        let items: [NativePlannedItem]
        let month: NativePlannedMonth
        let groups: [NativePlannedDay]
        let cost: NativeSubscriptionMonthCost
        let plan: NativeSubscriptionPlan
        let wholeMonth: NativePlannedDay
        let handledDay: NativePlannedDay
        let stillToComeDay: NativePlannedDay
        let hours: NativePlannedHours
    }

    struct NativePlannedHours: Sendable {
        let month: ExactRational?
        let handled: ExactRational?
        let stillToCome: ExactRational?
        let income: ExactRational?
        let forecast: ExactRational?
        let costRows: [EntityID<Subscription>: ExactRational]
    }

    struct NativePlannedCalendarRequest: Sendable {
        struct Key: Hashable {
            let basis: CalculationReadBasis
            let today: FinancialDate
            let month: NativeStoryMonth
            let currency: Currency?
            let firstWeekday: Int
            let lifeTime: NativeLifeTime?
        }

        let read: FinancialEngineRead
        let today: FinancialDate
        let month: NativeStoryMonth
        let currency: Currency?
        let firstWeekday: Int
        let lifeTime: NativeLifeTime?

        var key: Key {
            .init(
                basis: read.basis, today: today, month: month, currency: currency, firstWeekday: firstWeekday,
                lifeTime: lifeTime)
        }

        static func hours(
            _ parts: [(amount: Money, date: FinancialDate)], lifeTime: NativeLifeTime, today: FinancialDate
        ) -> ExactRational? {
            var sum: ExactRational? = .zero
            for part in parts {
                let time = lifeTime.hours(
                    ExactRational(part.amount.amount), in: part.amount.currency, on: min(part.date, today))
                sum = NativeLifeTime.sum(sum, time)
            }
            return sum
        }

        static func rowHours(
            _ rows: [NativeSubscriptionMonthCostRow], lifeTime: NativeLifeTime, today: FinancialDate
        ) -> [EntityID<Subscription>: ExactRational] {
            rows.reduce(into: [:]) { result, row in
                result[row.id] = hours(row.charges.map { ($0.amount, $0.date) }, lifeTime: lifeTime, today: today)
            }
        }

        private func hours(_ parts: [(amount: Money, date: FinancialDate)]) -> ExactRational? {
            lifeTime.flatMap { Self.hours(parts, lifeTime: $0, today: today) }
        }

        private func hours(_ items: [NativePlannedItem], income: Bool = false) -> ExactRational? {
            hours(items.filter { $0.isIncome == income }.compactMap { item in item.amount.map { ($0, item.date) } })
        }

        func calculate() throws -> NativePlannedCalendarData {
            let book = read.ledger
            let window = try FinancialDateRange(start: try month.first, end: try month.last)
            let items = try NativePlannedCalendar.items(in: book, window: window, asOf: today)
            let cost = try NativeSubscriptionMonthCost.make(
                plans: book.planning.subscriptions, month: month, reportingCurrency: currency)
            let plan = try NativeSubscriptionPlan.make(
                plans: book.planning.subscriptions, today: today, reportingCurrency: currency)
            let handled = items.filter { $0.isHandled(asOf: today) }
            let pending = items.filter { !$0.isHandled(asOf: today) }
            let summed = NativePlannedHours(
                month: hours(items), handled: hours(handled), stillToCome: hours(pending),
                income: hours(items, income: true),
                forecast: hours(plan.months.flatMap(\.charges).map { ($0.amount, $0.date) }),
                costRows: lifeTime.map { Self.rowHours(cost.rows + cost.otherCurrency, lifeTime: $0, today: today) }
                    ?? [:])
            return .init(
                today: today, items: items,
                month: try NativePlannedCalendar.month(month, items: items, firstWeekday: firstWeekday),
                groups: try NativePlannedCalendar.groups(items),
                cost: cost, plan: plan,
                wholeMonth: try NativePlannedDay(date: try month.first, items: items),
                handledDay: try NativePlannedDay(date: today, items: handled),
                stillToComeDay: try NativePlannedDay(date: today, items: pending),
                hours: summed)
        }
    }
#endif
