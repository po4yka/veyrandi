import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static let norwegianLanguages: Set<String> = ["nb", "no", "nn"]
    static let kroneHomes: Set<String> = ["NOK", "SEK", "DKK", "ISK"]

    static let norwegianJoiners = Dictionary(
        uniqueKeysWithValues: norwegianLanguages.map {
            ($0, #"|og(?!\s+\d{1,2}\s?øre)|deretter|etterpå|pluss|samt"#)
        })

    static let norwegianFillerWords = Dictionary(
        uniqueKeysWithValues: norwegianLanguages.map {
            ($0, "|jeg|har|på|for|i|hos|med|brukte|brukt|betalte|betalt|kjøpte|kjøpt|kostet|koster|ca|omtrent|rundt")
        })

    static let norwegianRepeatWords: [(spaced: String, unspaced: String, rule: NativeCaptureRepeat)] = [
        ("av og til|fra tid til annen|jevnlig|noen ganger|med noen ukers mellomrom", "(?!)", .unclear),
        (
            #"hver måned|månedlig|(?<!tidligere )(?<!senere )i måneden|i mnd\.?|(?:per|pr\.?) (?:måned|mnd\.?)"#,
            "(?!)", .monthly
        ),
        (#"hver uke|ukentlig|(?<!tidligere )(?<!senere )i uken|(?:per|pr\.?) uke"#, "(?!)", .weekly),
        (#"hvert år|årlig|(?<!tidligere )(?<!senere )i året|(?:per|pr\.?) år"#, "(?!)", .yearly),
    ]

    static let norwegianTotalWords = "totalt|å betale|til betaling|i alt|til sammen"
    static let norwegianInvoiceWords = "faktura|forfall|forfallsdato|betalingsfrist"
    static let norwegianBalanceWords = "tilgjengelig|disponibelt|disponibel"
    static let norwegianIncomeWords =
        "lønn|lønnen|lønning|inntekt|innbetaling|mottok|mottatt|refusjon|tilbakebetaling|feriepenger|utbytte|pensjon"

    static func addNorwegianDates(_ add: DateRule, reading: Reading) {
        let days = [
            ("i forgårs|i forigårs|forgårs", -2), ("i går(?: kveld| morges)?|igår", -1),
            ("i dag|idag|i morges|i ettermiddag|i kveld", 0), ("i overmorgen|overimorgen", 2),
            ("i morgen|imorgen", 1),
        ]
        for (words, offset) in days {
            add(#"(?<!\p{L})(?:"# + words + #")(?!\p{L})"#) { _, today in shifted(today, days: offset) }
        }
        guard reading.language.map(norwegianLanguages.contains) == true else { return }
        let months = [
            "jan", "feb", "mar", "apr", "mai", "jun", "jul", "aug", "sep", "okt", "nov", "des",
        ]
        let names =
            "januar|februar|mars|april|mai|juni|juli|august|september|oktober|november|desember|"
            + #"(?:jan|feb|mar|apr|jun|jul|aug|sept?|okt|nov|des)(?!\p{L})"#
        add(#"(?<![\d.,])(\d{1,2})\.?\s+("# + names + #")(?![\p{L}])\.?(?!\s+(?:19|20)\d{2})"#) { parts, today in
            guard let index = months.firstIndex(of: String(parts[2].lowercased().prefix(3))) else { return nil }
            let month = String(index + 1)
            if let date = day(String(today.year), month, parts[1]), date <= today { return date }
            return day(String(today.year - 1), month, parts[1])
        }
    }

    static func norwegianScaled(
        _ amount: (value: ExactDecimal, end: String.Index), in text: String, language: String?
    ) -> (value: ExactDecimal, end: String.Index) {
        guard language.map(norwegianLanguages.contains) == true else { return amount }
        let pattern =
            #/[ \u{00A0}]?(?:(tusen|tus\.)|(millioner|million|mill\.?)|(milliarder|milliard|mrd\.?))(?!\p{L})/#
            .ignoresCase()
        guard let match = text[amount.end...].prefixMatch(of: pattern) else { return amount }
        let factor: Decimal = match.1 != nil ? 1_000 : match.2 != nil ? 1_000_000 : 1_000_000_000
        guard let value = ExactDecimal(exactly: "\(amount.value.decimalValue * factor)") else { return amount }
        return (value, match.range.upperBound)
    }

    private static func kroneCode(_ home: String?) -> String {
        home.flatMap { kroneHomes.contains($0) ? $0 : nil } ?? unknownCurrencyCode
    }

    static func norwegianCurrencyAfter(
        _ start: String.Index, in text: String, home: String?
    ) -> (end: String.Index, code: String)? {
        let pattern = #/(?:(norske|svenske|danske) kroner|(kroner|krone|kr\.?)|(pund))(?!\p{L})/#.ignoresCase()
        guard let match = text[start...].prefixMatch(of: pattern) else { return nil }
        let nation = match.1.map { ["norske": "NOK", "svenske": "SEK", "danske": "DKK"][$0.lowercased()] ?? "NOK" }
        let code = nation ?? (match.3 != nil ? "GBP" : kroneCode(home))
        return (match.range.upperBound, code)
    }

    static func norwegianCurrencyBefore(
        _ cursor: String.Index, in text: String, home: String?
    ) -> (start: String.Index, code: String)? {
        var end = cursor
        if end > text.startIndex, "\u{00A0}\u{202F}".contains(text[text.index(before: end)]) {
            end = text.index(before: end)
        }
        let head = text[..<end]
        guard let mark = ["kr.", "Kr.", "KR.", "kr", "Kr", "KR"].first(where: head.hasSuffix) else { return nil }
        let start = text.index(end, offsetBy: -mark.count)
        guard !NativeEastAsianText.joinsWords(text[..<start].last) else { return nil }
        return (start, kroneCode(home))
    }
}
