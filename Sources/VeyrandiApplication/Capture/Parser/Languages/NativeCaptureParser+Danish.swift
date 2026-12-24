import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static let danishRepeatWords: [(spaced: String, unspaced: String, rule: NativeCaptureRepeat)] = [
        ("regelmæssigt|af og til|indimellem|med få ugers mellemrum", "(?!)", .unclear),
        ("hver måned|månedligt|månedlig|om måneden|pr\\.? måned|pr\\.? md\\.?", "(?!)", .monthly),
        ("hver uge|ugentligt|ugentlig|om ugen|pr\\.? uge", "(?!)", .weekly),
        ("hvert år|årligt|årlig|om året|pr\\.? år", "(?!)", .yearly),
    ]
    static let danishTotalWords = "i alt|ialt|at betale|samlet beløb|beløb i alt"
    static let danishInvoiceWords =
        "regning|forfaldsdato|forfalder|betalingsfrist|betales senest|indbetalingskort|girokort"
    static let danishBalanceWords = "disponibelt|disponibel|til rådighed"
    static let danishIncomeWords = "løn|indtægt(?:er)?|modtaget|modtog|refusion|tilbagebetaling|feriepenge|udbytte|"
    static let danishFillerWords =
        "|for|på|hos|til|jeg|har|købte|købt|betalte|betalt|brugte|brugt|kostede|koster|omkring|cirka|ca\\."
    static let danishJoiners = #"|og(?!\s+\d)|derefter|bagefter"#
    static let danishMonthNames = [
        "januar", "februar", "marts", "april", "maj", "juni", "juli", "august", "september", "oktober", "november",
        "december",
    ]

    private static let kroneHomes: Set<String> = ["DKK", "NOK", "SEK", "ISK"]

    static func danishCurrency(_ word: String, home: String?) -> String? {
        if word == "dkk" { return "DKK" }
        guard ["kr", "krone", "kroner"].contains(word) else { return nil }
        return home.flatMap { kroneHomes.contains($0) ? $0 : nil } ?? unknownCurrencyCode
    }

    static func danishCurrencyBefore(
        _ cursor: String.Index, in text: String, home: String?
    ) -> (start: String.Index, code: String)? {
        guard let match = text[..<cursor].suffix(4).firstMatch(of: #/(?:^|[^\p{L}])([Kk]r\.?)$/#),
            let code = danishCurrency("kr", home: home)
        else { return nil }
        return (match.1.startIndex, code)
    }

    static func danishScaled(
        _ amount: (value: ExactDecimal, end: String.Index), in text: String, reading: Reading
    ) -> (value: ExactDecimal, end: String.Index) {
        guard reading.language == "da" || reading.homeCurrency == "DKK" else { return amount }
        let thousand = #/tusinde?(?!\p{L})|t\.?(?=kr(?!\p{L}))/#.ignoresCase()
        let million = #/(?:mio\.?|millioner|million)(?!\p{L})/#.ignoresCase()
        let billion = #/(?:mia\.?|milliarder|milliard)(?!\p{L})/#.ignoresCase()
        var rest = text[amount.end...]
        if let first = rest.first, first == " " || first == "\u{00A0}" { rest = rest.dropFirst() }
        let units: [(Regex<Substring>, Decimal)] = [
            (thousand, 1_000), (million, 1_000_000), (billion, 1_000_000_000),
        ]
        for (unit, factor) in units {
            guard let match = rest.prefixMatch(of: unit),
                let value = ExactDecimal(exactly: "\(amount.value.decimalValue * factor)")
            else { continue }
            return (value, match.range.upperBound)
        }
        return amount
    }

    static func addDanishDates(_ add: DateRule, reading: Reading) {
        add(#"(?<![\d/])(\d{1,2})/(\d{1,2})[ ]?-[ ]?((?:20)?\d{2})(?![\d/-])"#) { parts, _ in
            day(parts[3].count == 2 ? "20" + parts[3] : parts[3], parts[2], parts[1])
        }
        guard reading.language == nil || reading.language == "da" else { return }
        let relative = [
            ("i dag|i morges|i aftes(?!$)", 0), ("i forgårs", -2), ("i går(?: aftes| morges)?", -1),
            ("i overmorgen", 2), ("i morgen", 1),
        ]
        for (words, days) in relative {
            add(#"(?<!\p{L})(?:"# + words + #")(?!\p{L})"#) { _, today in shifted(today, days: days) }
        }
    }
}
