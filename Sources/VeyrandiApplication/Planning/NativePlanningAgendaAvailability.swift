public import VeyrandiCore

extension NativePlannedCalendar {
    public static func agendaIfAvailable(in book: LedgerBook, today: FinancialDate) -> NativePlannedAgenda? {
        do { return try agenda(in: book, today: today) } catch { return nil }
    }

    public static func days(of week: NativeCalendarWeek, in book: LedgerBook, today: FinancialDate)
        -> [NativePlannedDay]
    {
        guard let first = week.days.first, let last = week.days.last,
            let window = FinancialDateRange.ifValid(start: first, end: last)
        else { return [] }
        let items: [NativePlannedItem]
        do { items = try self.items(in: book, window: window, asOf: today) } catch { return [] }
        return week.days.compactMap { date in
            NativePlannedDay.ifValid(date: date, items: items.filter { $0.date == date })
        }
    }
}

extension NativePlannedDay {
    public static func ifValid(date: FinancialDate, items: [NativePlannedItem]) -> NativePlannedDay? {
        do { return try NativePlannedDay(date: date, items: items) } catch { return nil }
    }
}

extension NativeCalendarWeek {
    public static func ifAvailable(containing day: FinancialDate, firstWeekday: Int, movedBy weeks: Int)
        -> NativeCalendarWeek?
    {
        do { return try NativeCalendarWeek(containing: day, firstWeekday: firstWeekday).moved(by: weeks) } catch {
            return nil
        }
    }
}
