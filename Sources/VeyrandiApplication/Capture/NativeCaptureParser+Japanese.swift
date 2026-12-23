import Foundation

extension NativeCaptureParser {
    static func halfWidthFigures(_ text: String) -> String {
        let halved = text.replacing(#/[\uFF04\uFF05\uFF0B\uFF0D\uFF0E\uFF0F-\uFF19\uFF1A\uFFE5]/#) { match in
            String(match.output).applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? String(match.output)
        }
        return regex(#"(?<=[0-9])\x{FF0C}(?=[0-9]{3})"#).stringByReplacingMatches(
            in: halved, range: NSRange(halved.startIndex..., in: halved), withTemplate: ",")
    }

    static let unspacedLetters = #"\p{Han}\p{Hiragana}\p{Katakana}\u30FC\uFF66-\uFF9F"#
    static let spacedLetter = #"[\p{L}&&[^"# + unspacedLetters + "]]"

    static func isSpacedLetter(_ character: Character) -> Bool {
        matches("^" + spacedLetter, in: String(character))
    }

    static func japaneseRepeat(_ rule: NativeCaptureRepeat) -> String {
        switch rule {
        case .monthly: "毎月|月々"
        case .weekly: "毎週"
        case .yearly: "毎年"
        case .unclear: "定期的に|ときどき"
        }
    }

    static func withoutJapaneseFiller(_ value: String) -> String {
        let pattern =
            #"(?:で|に|を)?(?:使った|使いました|払った|払いました|支払った|支払いました|買った|買いました)"#
            + #"|約(?=\s)|(?<=[\p{Han}\p{Katakana}\u30FC])(?:で|に|を)(?=\s|$)|^\s*の"#
        return regex(pattern).stringByReplacingMatches(
            in: value, range: NSRange(value.startIndex..., in: value), withTemplate: " ")
    }

    static func number(_ token: String, decimalSeparator: Character?) -> String? {
        for (unit, factor) in [(Character("万"), Decimal(10_000)), (Character("千"), Decimal(1_000))] {
            guard let index = token.firstIndex(of: unit) else { continue }
            guard token.count <= 32 else { return nil }
            let head = String(token[..<index])
            let tail = String(token[token.index(after: index)...])
            guard let high = decimal(head, decimalSeparator: decimalSeparator),
                let low = tail.isEmpty ? Decimal.zero : decimal(tail, decimalSeparator: decimalSeparator)
            else { return nil }
            return (high * factor + low).description
        }
        return canonicalNumber(token, decimalSeparator: decimalSeparator)
    }

    private static func decimal(_ token: String, decimalSeparator: Character?) -> Decimal? {
        guard let canonical = number(token, decimalSeparator: decimalSeparator),
            canonical.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == ".") })
        else { return nil }
        return Decimal(string: canonical, locale: Locale(identifier: "en_US_POSIX"))
    }

    static func unspacedCurrency(_ rest: Substring) -> (end: String.Index, code: String)? {
        let words = [("円", "JPY"), ("ドル", "USD"), ("ユーロ", "EUR"), ("ポンド", "GBP"), ("ウォン", "KRW")]
        guard let (word, code) = words.first(where: { rest.hasPrefix($0.0) }) else { return nil }
        return (rest.index(rest.startIndex, offsetBy: word.count), code)
    }

    static func endsUnspacedAmount(_ rest: Substring) -> Bool {
        ["で", "に", "を", "の", "だった", "でした", "使", "払", "支払"].contains { rest.hasPrefix($0) }
    }
}
