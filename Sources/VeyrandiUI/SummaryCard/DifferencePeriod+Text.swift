import Foundation

extension DifferencePeriod {
    /// The period as the system format writes it: the day and the abbreviated month of a range, or the month and
    /// year of a future month. It never breaks across lines.
    func text(locale: Locale) -> String {
        let text: String
        if timing == .future {
            let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            text = start.formatted(style.month(.abbreviated).year())
        } else {
            let style = Date.IntervalFormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            text = (start..<end).formatted(style.day().month(.abbreviated))
        }
        return Self.unbreakable(text)
    }

    /// U+202F alone still allows a break after an en dash (UAX #14 LB12a), and an em dash allows a break on both
    /// sides, so a word joiner (U+2060) surrounds each dash.
    static func unbreakable(_ text: String) -> String {
        text.replacingOccurrences(of: " ", with: "\u{00A0}")
            .replacingOccurrences(of: "\u{2009}", with: "\u{202F}")
            .replacingOccurrences(of: "\u{2013}", with: "\u{2060}\u{2013}\u{2060}")
            .replacingOccurrences(of: "\u{2014}", with: "\u{2060}\u{2014}\u{2060}")
    }

    /// The month name that starts the Future sentence.
    func month(_ locale: Locale) -> String {
        let style = Date.FormatStyle(
            locale: locale, calendar: calendar, timeZone: calendar.timeZone, capitalizationContext: .beginningOfSentence
        )
        return start.formatted(style.month(.wide))
    }
}
