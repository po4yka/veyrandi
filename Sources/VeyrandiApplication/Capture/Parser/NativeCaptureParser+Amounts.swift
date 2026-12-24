import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static func amounts(
        in text: String, excluding excluded: [Range<String.Index>], reading: Reading
    ) -> [AmountMatch] {
        let integer = reading.spaceGroups ? #"(?:\d{1,3}(?:[ \u00A0\u202F]\d{3})+|\d+)"# : #"\d+"#
        let regex = regex(amountPattern(integer: integer))
        let korean = koreanAmounts(in: text, excluding: excluded, integer: integer, reading: reading)
        let vietnamese = vietnameseAmounts(in: text, excluding: excluded, reading: reading)
        let swedishTimes = swedishNonAmounts(in: text, reading: reading)
        let swedish = swedishAmounts(in: text, excluding: excluded + swedishTimes, integer: integer, reading: reading)
        let scripted = korean + vietnamese + swedish
        let nonAmounts = vietnameseNonAmounts(in: text, reading: reading) + swedishTimes
        let excluded = excluded + scripted.map(\.range) + nonAmounts
        var result: [AmountMatch] = []
        var weights: [Int] = []
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let range = Range(match.range, in: text),
                !excluded.contains(where: { $0.overlaps(range) }),
                result.last.map({ $0.range.upperBound <= range.lowerBound }) ?? true,
                let found = amount(at: range, in: text, reading: reading)
            else { continue }
            if found.weighs { weights.append(result.count) }
            result.append(found.match)
        }
        let hasPrice = result.indices.contains { index in
            !weights.contains(index)
                && (result[index].currencyCode != nil || text[result[index].range].contains { $0 == "." || $0 == "," })
        }
        if hasPrice { result = result.indices.filter { !weights.contains($0) }.map { result[$0] } }
        return (result + scripted).sorted { $0.range.lowerBound < $1.range.lowerBound }
    }

    private static func amountPattern(integer: String) -> String {
        let totals =
            "totaal|totaalbedrag|bedrag|te betalen|"
            + "total|sum|due|to pay|итог|итого|всего|сумма|к оплате|summe|gesamt|gesamtbetrag|zu zahlen|"
            + "montant|à payer|totale|da pagare|valor|soma|a pagar|importe|monto|suma|toplam|tutar|ödenecek|"
            + "razem|do zapłaty|łącznie|tổng|tổng cộng|tổng tiền|thành tiền|tong cong|thanh tien|"
            + "סה״כ|סה\"כ|סך הכל|לתשלום|סכום|"
            + "합계|총액|금액|الإجمالي|المجموع|المبلغ|jumlah|合计|总计|总额|总价|实付|应付|金额|合計|總計|總額|總金額|應付|實付|應繳|"
            + "ยอดรวม|รวมเงิน|ยอดสุทธิ|ยอดชำระ|รวมทั้งสิ้น|कुल|योग|राशि|"
            + ukrainianTotals + "|"
            + [finnishTotalWords, swedishTotalWords, danishTotalWords, norwegianTotalWords].joined(separator: "|")
        let afterTotal = #"(?<=(?i:"# + totals + #"):)"#
        let letters = #"[\p{L}--[\p{Han}\p{Hiragana}\p{Katakana}\u30FC\uFF66-\uFF9F\p{Thai}]]"#
        let before =
            [
                "(?<!尾号|卡号|单号|尾号：|卡号：|单号：|เลขที่|เลขที่ |เลขท้าย|เลขท้าย )(?:(?<![[",
                letters,
                #"]\d.,٫٬:/*•%٪])(?<!\d،)|(?<=\p{Lu}{3})|(?<=S/)|(?<=(?<!\p{L})[وبل]ـ?)|(?<=(?<!\p{L})(?i:rp)\.?)|"#,
                #"(?<=(?<!\p{L})[ובלמהכש]{1,2})|"#,
                #"(?<=रु\.)|(?<=रू\.)|"#,
                #"(?<=(?<!\p{L})(?i:rs)\.)|(?<=(?<!\p{L})(?i:rs))|(?<=(?<!\p{L})(?i:kr)\.?)|"#,
                afterTotal,
                ")",
            ].joined()
        return before + #"(?>"# + integer + #"(?:[.,٫٬]\d+)*(?:,[-–—]{1,2}(?![\d\p{L}]))?)"#
            + #"(?![\d:/%٪]|،\d|[ \u00A0\u202F][%٪])"#
    }

    private static func amount(
        at range: Range<String.Index>, in text: String, reading: Reading
    ) -> (match: AmountMatch, weighs: Bool)? {
        guard let canonical = canonicalNumber(String(text[range]), decimalSeparator: reading.decimalSeparator),
            let number = ExactDecimal(exactly: canonical),
            let plain = scaled(number, at: range, in: text, home: reading.homeCurrency)
        else { return nil }
        let base = multiplied(plain, in: text)
        let nordic = danishScaled(base, in: text, reading: reading)
        let western = reading.language == "pl" ? base : swedishScaled(dutchScaled(nordic, in: text), in: text)
        let local = norwegianScaled(western, in: text, language: reading.language)
        let grouped = indonesianScaled(local.value, after: local.end, in: text, language: reading.language) ?? local
        guard let slavic = polishScaled(grouped.value, after: grouped.end, in: text) else { return nil }
        var (value, end) = finnishScaled(slavic, in: text)
        guard !isWeight(after: end, in: text) else { return nil }
        let home = reading.homeCurrency
        var suffix = currencyAfter(end, in: text, home: home, language: reading.language)
        if let grosze = polishGrosze(
            value, currency: suffix?.code, after: suffix?.end ?? end, in: text,
            language: reading.language)
        {
            (value, end) = (grosze.value, grosze.end)
            suffix = (grosze.end, grosze.code)
        }
        let kana = text.unicodeScalars.contains { (0x3041...0x30FF).contains($0.value) }
        if suffix == nil, continuesWord(text[end...], home: home, inKanaText: kana) { return nil }
        let prefix = currencyBefore(range.lowerBound, in: text, home: home)
        if prefix == nil, range.lowerBound > text.startIndex,
            NativeEastAsianText.joinsWords(text[text.index(before: range.lowerBound)]),
            !NativeArabicText.isPrefix(text[..<range.lowerBound]),
            !NativeHebrewText.isPrefix(text[..<range.lowerBound])
        {
            return nil
        }
        let yenSign = prefix.map { text[$0.start] == "¥" || text[$0.start] == "￥" } ?? false
        let code = yenSign ? suffix?.code ?? prefix?.code : prefix?.code ?? suffix?.code
        let total = withKopiykas(value, code: code, end: suffix?.end ?? end, in: text, language: reading.language)
        let found = AmountMatch(
            range: (prefix?.start ?? range.lowerBound)..<total.end, value: total.value, currencyCode: total.code)
        return (found, prefix == nil && isProductWeight(after: end, in: text))
    }

    private static let counters = Set("个杯瓶份张件本只条位次天人斤月日号年点块塊公米度折個張號歲碗包盒雙臺台部筆週周點")

    private static func continuesWord(_ rest: Substring, home: String?, inKanaText: Bool) -> Bool {
        guard let next = rest.first else { return false }
        if NativeEastAsianText.joinsWords(next) || counters.contains(next) || NativeThaiText.isCounted(rest) {
            return true
        }
        guard next.isLetter, inKanaText || home == "JPY" else { return false }
        return !["で", "に", "を", "の", "だった", "でした", "使", "払", "支払"].contains { rest.hasPrefix($0) }
    }

    static func canonicalNumber(_ token: String, decimalSeparator: Character? = nil) -> String? {
        NativeArabicText.number(token) ?? pointedNumber(token, decimalSeparator: decimalSeparator)
    }

    private static func pointedNumber(_ token: String, decimalSeparator: Character?) -> String? {
        let decimalSeparator = decimalSeparator == "٫" ? "." : decimalSeparator
        let digits = NativeEastAsianText.halfwidth(token).replacing(#/,[-–—]+$/#, with: "")
            .filter { ![" ", "\u{00A0}", "\u{202F}"].contains($0) }
        let separators = digits.indices.filter { digits[$0] == "." || digits[$0] == "," }
        guard let last = separators.last else { return digits }
        let groups = digits.split(omittingEmptySubsequences: false, whereSeparator: { $0 == "." || $0 == "," })
        guard groups.allSatisfy({ group in !group.isEmpty && group.allSatisfy { $0.isASCII } }) else { return nil }
        let kinds = Set(separators.map { digits[$0] })
        let tail = digits[digits.index(after: last)...]
        let decimal: Bool
        if kinds.count == 2 {
            guard separators.dropLast().allSatisfy({ digits[$0] != digits[last] }) else { return nil }
            decimal = true
        } else if separators.count > 1 {
            guard tail.count == 3 else { return nil }
            decimal = false
        } else if tail.count == 3 {
            guard digits[last] != decimalSeparator else { return nil }
            decimal = false
        } else {
            decimal = true
        }
        let integerGroups = decimal ? groups.dropLast() : groups[...]
        if integerGroups.count > 1 {
            guard (1...3).contains(integerGroups.first?.count ?? 0),
                integerGroups.dropFirst().allSatisfy({ $0.count == 3 })
                    || kinds.first == "," && !decimal && isIndianGrouping(Array(integerGroups))
                    || digits[separators[0]] == "," && decimal && isIndianGrouping(Array(integerGroups))
            else { return nil }
        }
        let integer = integerGroups.joined()
        return decimal ? integer + "." + tail : integer
    }

    private static func isWeight(after index: String.Index, in text: String) -> Bool {
        matches(#"^[ \u00A0]?(?:pounds?\s+of|libras?\s+de)(?!\p{L})"#, in: String(text[index...].prefix(16)))
    }

    private static func isProductWeight(after index: String.Index, in text: String) -> Bool {
        let words = #"of|for|on|at|in|to|from|per|each|and|or|a|an|the|by|with"#
        return matches(
            #"^[ \u00A0]?pounds?[ \u00A0]+(?!(?:"# + words + #")(?!\p{L}))\p{L}"#,
            in: String(text[index...].prefix(24)))
    }
}
