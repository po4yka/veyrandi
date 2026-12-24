import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static let koreanParticles =
        "이었습니다|이었어요|이었다|였어요|였다|이에요|예요|이요|이야|입니다|이랑|하고|이고|이며|인데|이나|밖에|짜리|어치|"
        + "에는|에서|으로|부터|까지|동안|정도|은|는|이|가|을|를|의|에|로|도|만|씩|쯤|와|과|랑|요"

    static func koreanAmounts(
        in text: String, excluding excluded: [Range<String.Index>], integer: String, reading: Reading
    ) -> [AmountMatch] {
        let number = integer + #"(?:[.,]\d+)*"#
        let currency = "(원(?!두|룸|피스)|달러|유로|엔(?!진)|위안)"
        let particle = "(?:(?:" + koreanParticles + #")(?!\p{L}))?"#
        let pattern =
            [
                #"(?<![\d.,])((?>"#,
                number,
                "(?: ?[억만천백십](?: ?",
                number,
                "(?= ?(?:[억만천백십]|",
                currency,
                ")))?)*))(?: ?",
                currency,
                particle,
                "|(?=(?:(?:",
                koreanParticles,
                #")(?!\p{L}))|(?![\p{L}\d:/%])))"#,
            ].joined()
        let codes = ["원": "KRW", "달러": "USD", "유로": "EUR", "엔": "JPY", "위안": "CNY"]
        return regex(pattern).matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { match in
            guard let range = Range(match.range, in: text), let numbers = Range(match.range(at: 1), in: text),
                !excluded.contains(where: { $0.overlaps(range) })
            else { return nil }
            let suffix = Range(match.range(at: match.numberOfRanges - 1), in: text).flatMap { codes[String(text[$0])] }
            let prefix = currencyBefore(range.lowerBound, in: text, home: reading.homeCurrency)
            let token = text[numbers]
            guard suffix != nil || token.contains(where: { "억만천백십".contains($0) }),
                let value = koreanValue(token, decimalSeparator: reading.decimalSeparator)
            else { return nil }
            return .init(
                range: (prefix?.start ?? range.lowerBound)..<range.upperBound, value: value,
                currencyCode: prefix?.code ?? suffix)
        }
    }

    private static func koreanValue(_ token: Substring, decimalSeparator: Character?) -> ExactDecimal? {
        let small: [Character: Decimal] = ["십": 10, "백": 100, "천": 1_000]
        let big: [Character: Decimal] = ["만": 10_000, "억": 100_000_000]
        var total = Decimal.zero, section = Decimal.zero
        var lastSmall = Decimal(10_000), lastBig = Decimal.greatestFiniteMagnitude
        var digits = ""
        func take() -> Decimal? {
            defer { digits = "" }
            guard digits.contains(where: \.isNumber) else { return .zero }
            return canonicalNumber(digits.trimmingCharacters(in: .whitespaces), decimalSeparator: decimalSeparator)
                .flatMap { Decimal(string: $0, locale: Locale(identifier: "en_US_POSIX")) }
        }
        for character in token {
            if let unit = small[character] {
                guard unit < lastSmall, let number = take() else { return nil }
                section += (number == 0 ? 1 : number) * unit
                lastSmall = unit
            } else if let unit = big[character] {
                guard unit < lastBig, let number = take() else { return nil }
                total += (section + number) * unit
                section = 0
                lastBig = unit
                lastSmall = 10_000
            } else {
                digits.append(character)
            }
        }
        guard let rest = take() else { return nil }
        return ExactDecimal(exactly: "\(total + section + rest)")
    }
}
