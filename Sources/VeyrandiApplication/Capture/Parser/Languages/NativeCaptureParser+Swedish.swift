import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static let swedishRepeatWords: [(spaced: String, unspaced: String, rule: NativeCaptureRepeat)] = [
        ("oregelbundet|regelbundet|då och då|ibland|med jämna mellanrum", "(?!)", .unclear),
        (
            #"varje månad|månadsvis|per månad|en gång i månaden|(?<!tidigare )(?<!senare )i månaden"#,
            "(?!)", .monthly
        ),
        ("varje vecka|veckovis|per vecka|en gång i veckan", "(?!)", .weekly),
        ("varje år|årligen|årsvis|per år|en gång om året|om året", "(?!)", .yearly),
    ]
    static let swedishTotalWords = "totalt|att betala|summa|slutsumma|totalbelopp"
    static let swedishInvoiceWords = "faktura|förfallodatum|förfallodag|betala senast|oss tillhanda|att betala"
    static let swedishBalanceWords = "tillgängligt belopp|disponibelt belopp|disponibelt|kvar på kontot"
    static let swedishIncomeWords =
        #"lön|lönen|semesterlön|inkomst|inkomsten|inkomster|skatteåterbäring|återbäring|återbetalning|"#
        + #"utdelning|barnbidrag|studiemedel|insättning|fick betalt|tjänade|sålde|"#
    static let swedishJoiners = [
        "sv": #"|(?<!då )och(?!\s+\d{1,2}\s?öre)|sen|sedan(?!\s+(?:19|20)\d{2})|samt|därefter"#
    ]
    static let swedishShortWords = [
        "sv": "|för|på|hos|jag|betalade|betalat|köpte|köpt|kostade|kostar|spenderade|ungefär|cirka|ca|drygt"
    ]
    private static let swedishCurrencyWords: [String: Set<String>] = [
        "EUR": ["euron"], "USD": ["dollarn"], "GBP": ["pund"], "SEK": ["sek"],
    ]
    private static let kronaHomes: Set<String> = ["SEK", "NOK", "DKK", "ISK"]

    static func swedishCurrency(_ word: String, home: String?) -> String? {
        let krona = home.flatMap { kronaHomes.contains($0) ? $0 : nil }
        if word == "kr" { return krona }
        if ["krona", "kronan", "kronor", "kronorna"].contains(word) { return krona ?? "SEK" }
        return swedishCurrencyWords.first { $0.value.contains(word) }?.key
    }

    static func addSwedishDates(_ add: DateRule, reading: Reading) {
        let names =
            "januari|februari|mars|april|maj|juni|juli|augusti|september|oktober|november|december|"
            + "jan|feb|mar|apr|jun|jul|aug|sept|sep|okt|nov|dec"
        let months = ["jan", "feb", "mar", "apr", "maj", "jun", "jul", "aug", "sep", "okt", "nov", "dec"]
        @Sendable func month(_ name: String) -> String? {
            months.firstIndex(of: String(name.lowercased().prefix(3))).map { String($0 + 1) }
        }
        let named = #"(?<![\d.,])(?:den\s+)?(\d{1,2})(?::[ae])?\s+("# + names + #")(?!\p{L})\.?"#
        add(named + #",?\s+((?:19|20)\d{2})(?!\d|\s*(?:kr|SEK|:-))"#) { parts, _ in
            month(parts[2]).flatMap { day(parts[3], $0, parts[1]) }
        }
        if reading.language == "sv" {
            add(named) { parts, today in
                guard let month = month(parts[2]) else { return nil }
                if let date = day(String(today.year), month, parts[1]), date <= today { return date }
                return day(String(today.year - 1), month, parts[1])
            }
        }
        let relative = [
            ("idag|i dag|i morse|i förmiddags|i eftermiddags|ikväll|i kväll", 0), ("i förrgår|förrgår", -2),
            ("igår|i går", -1), ("i övermorgon|övermorgon", 2), ("imorgon|i morgon", 1),
        ]
        for (words, days) in relative {
            add(#"(?<!\p{L})(?:"# + words + #")(?!\p{L})"#) { _, today in shifted(today, days: days) }
        }
    }

    static func swedishScaled(
        _ amount: (value: ExactDecimal, end: String.Index), in text: String
    ) -> (value: ExactDecimal, end: String.Index) {
        let thousand = #"(tusen(?!\p{L})|t(?=kr(?!\p{L}))|k(?=sek(?!\p{L})))"#
        let million = #"(miljon(?:er)?(?!\p{L})|milj\.|(?:mn|m)(?=kr(?!\p{L}))|m(?=sek(?!\p{L})))"#
        let billion = #"(miljard(?:er)?(?!\p{L})|md(?=kr(?!\p{L})))"#
        let pattern = #"^[ \u00A0\u202F]?(?:"# + thousand + "|" + million + "|" + billion + ")"
        let tail = String(text[amount.end...].prefix(16))
        guard
            let match = regex(pattern, caseInsensitive: true).firstMatch(
                in: tail, range: NSRange(tail.startIndex..., in: tail)),
            let found = Range(match.range, in: tail),
            let factor = zip(1..., [1_000, 1_000_000, 1_000_000_000] as [Decimal])
                .first(where: { match.range(at: $0.0).location != NSNotFound })?.1,
            let value = ExactDecimal(exactly: "\(amount.value.decimalValue * factor)")
        else { return amount }
        return (value, text.index(amount.end, offsetBy: tail[found].count))
    }

    static func swedishAmounts(
        in text: String, excluding excluded: [Range<String.Index>], integer: String, reading: Reading
    ) -> [AmountMatch] {
        guard reading.language == "sv" || reading.homeCurrency == "SEK" else { return [] }
        let home = reading.homeCurrency
        let whole = #"(?<![\p{L}\d.,:])("# + integer + #"(?:\.\d{3})*)"#
        let ore =
            whole + #"[ \u00A0]?(?:kr|kronor|SEK)[ \u00A0](?:och[ \u00A0])?(\d{1,2})[ \u00A0]?öre(?!\p{L})"#
        let oreAlone = #"(?<![\p{L}\d.,:])(\d{1,2})[ \u00A0]?öre(?!\p{L})"#
        let colon = whole + #"(?::(\d{2})(?![\d:])(?::[-–—])?|:[-–—](?!\d))"#
        var result: [AmountMatch] = []
        func each(_ pattern: String, _ make: ([String], Range<String.Index>) -> AmountMatch?) {
            for match in regex(pattern, caseInsensitive: true).matches(
                in: text, range: NSRange(text.startIndex..., in: text))
            {
                guard let range = Range(match.range, in: text),
                    !(excluded + result.map(\.range)).contains(where: { $0.overlaps(range) })
                else { continue }
                let parts = (0..<match.numberOfRanges).map {
                    Range(match.range(at: $0), in: text).map { String(text[$0]) } ?? ""
                }
                if let amount = make(parts, range) { result.append(amount) }
            }
        }
        func amount(_ digits: String, _ cents: String, _ range: Range<String.Index>, _ code: String?) -> AmountMatch? {
            let padded = cents.count == 1 ? "0" + cents : cents
            let plain = digits.filter(\.isNumber) + (padded.isEmpty ? "" : "." + padded)
            return ExactDecimal(exactly: plain).map { .init(range: range, value: $0, currencyCode: code) }
        }
        let krona = swedishCurrency("kronor", home: home)
        each(ore) { parts, range in amount(parts[1], parts[2], range, krona) }
        each(oreAlone) { parts, range in amount("0", parts[1], range, krona) }
        each(colon) { parts, range in
            swedishColonPrice(range, cents: parts[2], in: text, reading: reading).flatMap {
                amount(parts[1], parts[2], $0.range, $0.code)
            }
        }
        return result
    }

    private static func swedishColonPrice(
        _ range: Range<String.Index>, cents: String, in text: String, reading: Reading
    ) -> (range: Range<String.Index>, code: String?)? {
        var prefix = currencyBefore(range.lowerBound, in: text, home: reading.homeCurrency)
        var suffix = currencyAfter(
            range.upperBound, in: text, home: reading.homeCurrency, language: reading.language)
        let marked = text[range].last.map { "-–—".contains($0) } ?? false
        let parts = text[range].split(separator: ":")
        let hour = parts.first.flatMap { Int($0) }
        if !marked, hour.map({ $0 <= 24 }) == true, Int(cents).map({ $0 < 60 }) == true {
            if let found = prefix, text[..<found.start].reversed().drop(while: \.isWhitespace).first?.isNumber == true {
                prefix = nil
            }
            if let found = suffix, text[found.end...].drop(while: \.isWhitespace).first?.isNumber == true {
                suffix = nil
            }
            if prefix == nil, suffix == nil { return nil }
        }
        return (
            (prefix?.start ?? range.lowerBound)..<(suffix?.end ?? range.upperBound), prefix?.code ?? suffix?.code
        )
    }

    static func swedishNonAmounts(in text: String, reading: Reading) -> [Range<String.Index>] {
        guard reading.language == "sv" else { return [] }
        let pattern = #"(?<!\p{L})(?:kl\.?|klockan)[ \u00A0]?\d{1,2}[.:]\d{2}(?!\d)"#
        return regex(pattern, caseInsensitive: true)
            .matches(in: text, range: NSRange(text.startIndex..., in: text))
            .compactMap { Range($0.range, in: text) }
    }
}
