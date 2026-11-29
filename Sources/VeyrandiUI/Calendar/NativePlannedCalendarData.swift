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
    }

    struct NativePlannedCalendarRequest: Sendable {
        struct Key: Hashable {
            let basis: CalculationReadBasis
            let today: FinancialDate
            let month: NativeStoryMonth
            let currency: Currency?
            let firstWeekday: Int
        }

        let read: FinancialEngineRead
        let today: FinancialDate
        let month: NativeStoryMonth
        let currency: Currency?
        let firstWeekday: Int

        var key: Key {
            .init(basis: read.basis, today: today, month: month, currency: currency, firstWeekday: firstWeekday)
        }

        func calculate() throws -> NativePlannedCalendarData {
            let book = read.ledger
            let window = try FinancialDateRange(start: try month.first, end: try month.last)
            let items = try NativePlannedCalendar.items(in: book, window: window, asOf: today)
            return .init(
                today: today, items: items,
                month: try NativePlannedCalendar.month(month, items: items, firstWeekday: firstWeekday),
                groups: try NativePlannedCalendar.groups(items),
                cost: try NativeSubscriptionMonthCost.make(
                    plans: book.planning.subscriptions, month: month, reportingCurrency: currency),
                plan: try NativeSubscriptionPlan.make(
                    plans: book.planning.subscriptions, today: today, reportingCurrency: currency),
                wholeMonth: try NativePlannedDay(date: try month.first, items: items),
                handledDay: try NativePlannedDay(date: today, items: items.filter { $0.isHandled(asOf: today) }),
                stillToComeDay: try NativePlannedDay(date: today, items: items.filter { !$0.isHandled(asOf: today) }))
        }
    }
#endif
