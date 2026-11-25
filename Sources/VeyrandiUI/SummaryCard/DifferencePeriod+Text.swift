import Foundation

extension DifferencePeriod {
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

    static func unbreakable(_ text: String) -> String {
        text.replacingOccurrences(of: " ", with: "\u{00A0}")
            .replacingOccurrences(of: "\u{2009}", with: "\u{202F}")
            .replacingOccurrences(of: "\u{2013}", with: "\u{2060}\u{2013}\u{2060}")
            .replacingOccurrences(of: "\u{2014}", with: "\u{2060}\u{2014}\u{2060}")
    }

    func month(_ locale: Locale) -> String {
        let style = Date.FormatStyle(
            locale: locale, calendar: calendar, timeZone: calendar.timeZone, capitalizationContext: .beginningOfSentence
        )
        return start.formatted(style.month(.wide))
    }
}
