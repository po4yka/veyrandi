import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static let polishRepeatWords: [(spaced: String, unspaced: String, rule: NativeCaptureRepeat)] = [
        ("regularnie|od czasu do czasu|co kilka tygodni", "(?!)", .unclear),
        ("co miesiąc|miesięcznie|w każdym miesiącu|raz w miesiącu", "(?!)", .monthly),
        ("co tydzień|tygodniowo|w każdym tygodniu|raz w tygodniu", "(?!)", .weekly),
        ("co roku|co rok|rocznie|corocznie|raz w roku|raz do roku", "(?!)", .yearly),
    ]
    static let polishTotalWords = "razem|łącznie|do zapłaty|należność ogółem|suma pln"
    static let polishInvoiceWords = "faktura|termin płatności|do zapłaty|zapłacić do"
    static let polishBalanceWords = "dostępne środki|dostępne|stan konta"
    static let polishIncomeWords =
        #"pensja|pensję|wynagrodzeni[ea]|wypłat[aęy](?! z bankomatu| w bankomacie| gotówki)|"#
        + #"przych[oó]d(?:u|y|ów|em)?|wpływ\p{L}*|"#
        + #"premi[aię]|zwrot\p{L}*|dosta(?:łem|łam|liśmy)|otrzyma\p{L}+|zarobi(?:łem|łam|liśmy)|"#
    static let polishFillerWords =
        #"|za|na|w|we|u|po|około|ok\.|wydał(?:em|am)|wydaliśmy|wydano|zapłaci(?:łem|łam|liśmy)|zapłacono|"#
        + #"kupi(?:łem|łam|liśmy)|kupiono|kosztował[aoy]?|kosztowały"#

    static func addPolishDates(_ add: DateRule) {
        let names =
            "stycznia|lutego|marca|kwietnia|maja|czerwca|lipca|sierpnia|września|października|listopada|grudnia|"
            + "sty|lut|mar|kwi|maj|cze|lip|sie|wrz|paź|paz|lis|gru"
        let months = ["sty", "lut", "mar", "kwi", "maj", "cze", "lip", "sie", "wrz", "paź", "lis", "gru"]
        let yearMark = #"(?:\s?r\.|\s?roku(?!\p{L}))?"#
        let named = #"(?<!\d)(\d{1,2})[\s\u00A0]+("# + names + #")(?!\p{L})\.?,?\s+((?:19|20)\d{2})(?!\d)"#
        add(named + yearMark) { parts, _ in
            let stem = String(parts[2].lowercased().prefix(3))
            return months.firstIndex(of: stem == "paz" ? "paź" : stem).flatMap {
                day(parts[3], String($0 + 1), parts[1])
            }
        }
        add(#"(?<![\d.])(\d{1,2})[.-](\d{1,2})[.-]((?:19|20)\d{2})\s?(?:r\.|roku(?!\p{L}))"#) { parts, _ in
            day(parts[3], parts[2], parts[1])
        }
        let relative = [("dzisiaj|dziś", 0), ("przedwczoraj", -2), ("wczoraj", -1), ("pojutrze", 2), ("jutro", 1)]
        for (words, days) in relative {
            add(#"(?<!\p{L})(?:"# + words + #")(?!\p{L})"#) { _, today in shifted(today, days: days) }
        }
    }

    static func polishScaled(
        _ value: ExactDecimal, after index: String.Index, in text: String
    ) -> (value: ExactDecimal, end: String.Index)? {
        let tail = String(text[index...].prefix(40))
        let thousand = #"(tys(?:\.|iące|ięcy|iąca|iąc)?)"#
        let million = #"(mln|milion(?:y|ów|a)?)"#
        let billion = #"(mld|miliard(?:y|ów|a)?)"#
        let pattern = #"^[ \u00A0\u202F]?(?:"# + thousand + "|" + million + "|" + billion + #")(?!\p{L})"#
        guard let match = polishMatch(pattern, in: tail), let found = Range(match.range, in: tail) else {
            return (value, index)
        }
        let spelled = #"^\s+(?:sto(?!\p{L})|\p{L}*(?:naście|dzieścia|dzieści|dziesiąt|ście|sta|set)(?!\p{L}))"#
        guard polishMatch(spelled, in: String(tail[found.upperBound...])) == nil else { return nil }
        let factor: Decimal =
            match.range(at: 1).location != NSNotFound
            ? 1_000 : match.range(at: 2).location != NSNotFound ? 1_000_000 : 1_000_000_000
        guard let scaled = ExactDecimal(exactly: "\(value.decimalValue * factor)") else { return nil }
        return (scaled, text.index(index, offsetBy: tail[found].count))
    }

    static func polishGrosze(
        _ value: ExactDecimal, currency: String?, after index: String.Index, in text: String, language: String?
    ) -> (value: ExactDecimal, code: String, end: String.Index)? {
        let tail = String(text[index...].prefix(24))
        let afterZloty = #"^[ \u00A0]?(?:i[ \u00A0])?(\d{1,2})[ \u00A0]?(?:gr|grosz(?:e|y)?)(?!\p{L})"#
        let alone = language == "pl" ? #"(?:gr|grosz(?:e|y)?)"# : #"grosz(?:e|y)?"#
        let zloty = value.decimalValue
        switch currency {
        case "PLN":
            var whole = Decimal()
            var source = zloty
            NSDecimalRound(&whole, &source, 0, .down)
            guard whole == zloty, let match = polishMatch(afterZloty, in: tail),
                let found = Range(match.range, in: tail), let digits = Range(match.range(at: 1), in: tail),
                let grosze = Decimal(string: String(tail[digits])),
                let total = ExactDecimal(exactly: "\(zloty + grosze / 100)")
            else { return nil }
            return (total, "PLN", text.index(index, offsetBy: tail[found].count))
        case nil:
            guard let match = polishMatch(#"^[ \u00A0]?"# + alone + #"(?!\p{L})"#, in: tail),
                let found = Range(match.range, in: tail), let total = ExactDecimal(exactly: "\(zloty / 100)")
            else { return nil }
            return (total, "PLN", text.index(index, offsetBy: tail[found].count))
        default:
            return nil
        }
    }

    private static func polishMatch(_ pattern: String, in text: String) -> NSTextCheckingResult? {
        regex(pattern, caseInsensitive: true).firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
    }
}
