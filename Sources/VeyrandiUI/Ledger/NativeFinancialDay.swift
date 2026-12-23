#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeFinancialDay {
        static func from(_ date: Date) -> FinancialDate? {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            let parts = calendar.dateComponents([.year, .month, .day], from: date)
            guard let year = parts.year, let month = parts.month, let day = parts.day else { return nil }
            return FinancialDate.ifValid(year: year, month: month, day: day)
        }

        static func display(_ day: FinancialDate) -> Date? {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            return calendar.date(from: DateComponents(year: day.year, month: day.month, day: day.day))
        }
    }

    extension Date.FormatStyle {
        func shown(in locale: Locale) -> Self {
            var style = self.locale(locale)
            style.calendar = locale.withFinancialMonths.calendar
            return style
        }
    }

    extension Date.IntervalFormatStyle {
        func shown(in locale: Locale) -> Self {
            var style = self.locale(locale)
            style.calendar = locale.withFinancialMonths.calendar
            return style
        }
    }

    extension NativeLedgerSession {
        func financialDay(_ reference: Date?) -> FinancialDate? { NativeFinancialDay.from(instant(reference)) }
    }
#endif
