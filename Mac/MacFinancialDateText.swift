import Foundation
import SwiftUI
import VeyrandiCore

struct MacFinancialDateText: View {
    let day: FinancialDate
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar

    var body: some View {
        if let label = Self.label(day, locale: locale, calendar: calendar) {
            Text(verbatim: label)
        }
    }

    nonisolated static func localDay(_ instant: Date) -> FinancialDate? {
        do { return try DomainTimeZone.day(of: instant, in: TimeZone.current) } catch { return nil }
    }

    nonisolated static func label(_ day: FinancialDate, locale: Locale, calendar: Calendar) -> String? {
        let components = DateComponents(
            calendar: Calendar(identifier: .gregorian), timeZone: .gmt,
            year: day.year, month: day.month, day: day.day)
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: .gmt).day().month().year()
        return components.date?.formatted(style)
    }
}
