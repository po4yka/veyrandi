extension ObligationCalendar {
    static func calendarDates(
        entry: AnchoredRecurrenceTerms, window: FinancialDateRange, limit: Int
    ) throws -> [FinancialDate] {
        let lower = max(window.start, entry.terms.effective.start, entry.anchor)
        let upper = min(window.end, entry.terms.effective.end)
        guard lower <= upper else { return [] }
        let bounds = try FinancialDateRange(start: lower, end: upper)
        switch entry.terms.settings.schedule {
        case .monthly: return try monthDates(entry: entry, window: bounds, limit: limit)
        case .yearly: return try yearDates(entry: entry, window: bounds, limit: limit)
        case .daily(let every), .interval(let every):
            return try dayDates(entry: entry, window: bounds, every: every, limit: limit)
        case .weekly: return try weekDates(entry: entry, window: bounds, limit: limit)
        }
    }

    static func dayDates(
        entry: AnchoredRecurrenceTerms, window: FinancialDateRange, every: Int, limit: Int
    ) throws -> [FinancialDate] {
        let offset = ceilingDivision(entry.anchor.days(to: window.start), by: every)
        var index = try seekIndex(base: GregorianDay.index(entry.anchor), offset: offset, stride: every)
        var dates: [FinancialDate] = []
        while index <= GregorianDay.index(window.end) {
            guard dates.count < limit else { throw DomainValidationError.outOfRange("calendar slot limit") }
            dates.append(try GregorianDay.date(at: index))
            let (next, overflow) = index.addingReportingOverflow(every)
            if overflow { break }
            index = next
        }
        return dates
    }

    static func monthDates(
        entry: AnchoredRecurrenceTerms, window: FinancialDateRange, limit: Int
    ) throws -> [FinancialDate] {
        guard case .monthly(let every, let day) = entry.terms.settings.schedule else {
            throw DomainValidationError.invalidState("monthly recurrence")
        }
        let anchorMonth = (entry.anchor.year - 1) * 12 + entry.anchor.month - 1
        let lowerMonth = (window.start.year - 1) * 12 + window.start.month - 1
        let offset = ceilingDivision(lowerMonth - anchorMonth, by: every)
        var index = try seekIndex(base: anchorMonth, offset: offset, stride: every)
        let last = (window.end.year - 1) * 12 + window.end.month - 1
        var result: [FinancialDate] = []
        while index <= last {
            let date = try adjustedDay(
                year: index / 12 + 1, month: index % 12 + 1, day: day, policy: entry.terms.settings.missingDay)
            if let date, window.contains(date) {
                guard result.count < limit else { throw DomainValidationError.outOfRange("calendar slot limit") }
                result.append(date)
            }
            let (next, overflow) = index.addingReportingOverflow(every)
            if overflow { break }
            index = next
        }
        return result
    }

    static func yearDates(
        entry: AnchoredRecurrenceTerms, window: FinancialDateRange, limit: Int
    ) throws -> [FinancialDate] {
        guard case .yearly(let every, let month, let day) = entry.terms.settings.schedule else {
            throw DomainValidationError.invalidState("annual recurrence")
        }
        let offset = ceilingDivision(window.start.year - entry.anchor.year, by: every)
        var year = try seekIndex(base: entry.anchor.year, offset: offset, stride: every)
        var dates: [FinancialDate] = []
        while year <= window.end.year {
            let date = try adjustedDay(year: year, month: month, day: day, policy: entry.terms.settings.missingDay)
            if let date, window.contains(date) {
                guard dates.count < limit else { throw DomainValidationError.outOfRange("calendar slot limit") }
                dates.append(date)
            }
            let (next, overflow) = year.addingReportingOverflow(every)
            if overflow { break }
            year = next
        }
        return dates
    }

    static func adjustedDay(year: Int, month: Int, day: Int, policy: MissingDayPolicy) throws -> FinancialDate? {
        let length = GregorianDay.monthLength(year: year, month: month)
        if day > length, policy == .skip { return nil }
        return try FinancialDate(year: year, month: month, day: min(length, day))
    }

    static func ceilingDivision(_ value: Int, by divisor: Int) -> Int {
        value / divisor + (value % divisor == 0 ? 0 : 1)
    }

    static func seekIndex(base: Int, offset: Int, stride: Int) throws -> Int {
        let (delta, productOverflow) = offset.multipliedReportingOverflow(by: stride)
        let (value, additionOverflow) = base.addingReportingOverflow(delta)
        guard !productOverflow, !additionOverflow else { throw DomainValidationError.outOfRange("calendar seek") }
        return value
    }

    static func weekDates(
        entry: AnchoredRecurrenceTerms, window: FinancialDateRange, limit: Int
    ) throws -> [FinancialDate] {
        guard case .weekly(let every, let weekdays) = entry.terms.settings.schedule else {
            throw DomainValidationError.invalidState("weekly recurrence")
        }
        let anchorIndex = GregorianDay.index(entry.anchor)
        let monday = anchorIndex - anchorIndex % 7
        let lowerIndex = GregorianDay.index(window.start)
        let upperIndex = GregorianDay.index(window.end)
        let firstWeek = (lowerIndex - monday) / 7
        let offset = firstWeek / every
        var weekIndex = try seekIndex(base: monday, offset: offset * 7, stride: every)
        var dates: [FinancialDate] = []
        while weekIndex <= upperIndex {
            for weekday in weekdays.sorted() {
                let index = weekIndex + weekday - 1
                if index >= lowerIndex, index <= upperIndex {
                    guard dates.count < limit else { throw DomainValidationError.outOfRange("calendar slot limit") }
                    dates.append(try GregorianDay.date(at: index))
                }
            }
            guard every <= (upperIndex - weekIndex) / 7 else { break }
            weekIndex += every * 7
        }
        return dates
    }
}
