#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// What the Planned view shows for one read. It is made once, off the main actor, so a body never calculates.
    struct NativePlannedCalendarData: Sendable {
        let today: FinancialDate
        let items: [NativePlannedItem]
        let month: NativePlannedMonth
        let groups: [NativePlannedDay]
        let cost: NativeSubscriptionMonthCost
        let plan: NativeSubscriptionPlan

        var handled: [NativePlannedItem] { items.filter { $0.isHandled(asOf: today) } }
        var stillToCome: [NativePlannedItem] { items.filter { !$0.isHandled(asOf: today) } }
    }

    /// The inputs of one Planned view and the key that decides when it is stale.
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
                    plans: book.planning.subscriptions, today: today, reportingCurrency: currency))
        }
    }
#endif
