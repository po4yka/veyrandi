import Foundation

public struct CalendarCurrencyTotal: Hashable, Sendable {
    public let currency: Currency
    public let payable: Money
    public let receivable: Money
    public let overduePayable: Money
    public let overdueReceivable: Money
    public let disputedPayable: Money
    public let disputedReceivable: Money
}

public struct ObligationCalendarDay: Hashable, Sendable {
    public let date: FinancialDate
    public let items: [ObligationCalendarItem]
    public let totals: [CalendarCurrencyTotal]
}

extension ObligationCalendar {
    public static func summarize(
        items: [ObligationCalendarItem], within window: FinancialDateRange
    ) throws -> [ObligationCalendarDay] {
        try DomainValidation.unique(items.map(\.obligation))
        if let space = items.first?.obligation.spaceID {
            for item in items { try item.obligation.require(spaceID: space) }
        }
        let selected = items.filter { window.contains($0.dueDate) && $0.status != .inactive }
        let groups = Dictionary(grouping: selected, by: \.dueDate)
        return try groups.keys.sorted().map { date in
            let dayItems = groups[date, default: []].sorted {
                $0.obligation.id.rawValue.uuidString < $1.obligation.id.rawValue.uuidString
            }
            let currencies = Set(dayItems.map { $0.due.currency }).sorted {
                if $0.code != $1.code { return $0.code < $1.code }
                return $0.minorUnits < $1.minorUnits
            }
            let totals = try currencies.map { try calendarTotal(items: dayItems, currency: $0) }
            return ObligationCalendarDay(date: date, items: dayItems, totals: totals)
        }
    }
    static func calendarTotal(items: [ObligationCalendarItem], currency: Currency) throws -> CalendarCurrencyTotal {
        let matching = items.filter { $0.due.currency == currency }
        let payable = matching.filter { $0.direction == .payable }
        let receivable = matching.filter { $0.direction == .receivable }
        return CalendarCurrencyTotal(
            currency: currency,
            payable: try DomainValidation.total(payable.map(\.remaining), currency: currency),
            receivable: try DomainValidation.total(receivable.map(\.remaining), currency: currency),
            overduePayable: try DomainValidation.total(payable.map(\.overdue), currency: currency),
            overdueReceivable: try DomainValidation.total(receivable.map(\.overdue), currency: currency),
            disputedPayable: try DomainValidation.total(payable.map(\.disputed), currency: currency),
            disputedReceivable: try DomainValidation.total(receivable.map(\.disputed), currency: currency))
    }

}
