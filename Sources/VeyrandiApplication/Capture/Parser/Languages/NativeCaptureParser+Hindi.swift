import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static let hindiDailySpending =
        #"(?<![\p{L}\p{M}])(?:के लिए|खर्च (?:किए|किया|हुए|हुआ)|भुगतान किया|दिए|दिया|भरे|भरा|खरीदा|ख़रीदा|"#
        + #"दूँगा|दूंगा|दूँगी|दूंगी|देना है|लगभग|करीब|क़रीब|लगे|लगा|पर|में|को)(?![\p{L}\p{M}])"#
    static let hindiTotalWords = hindiWholeWord("कुल योग|कुल राशि|कुल|देय राशि|भुगतान राशि")
    static let hindiInvoiceWords = hindiWholeWord("बिल|चालान|इनवॉइस|देय तिथि")
    static let hindiBalanceWords = hindiWholeWord("बैलेंस|शेष राशि|उपलब्ध राशि|उपलब्ध शेष|शेष")
    static let hindiIncomeWords = hindiWholeWord(
        "वेतन|सैलरी|तनख्वाह|तनख़्वाह|आय|आमदनी|रिफ़ंड|रिफंड|बोनस|कैशबैक|मिले|मिला|मिली|प्राप्त|जमा (?:हुए|हुआ)")
    static let hindiUnclearRepeat = "अक्सर|कभी-कभी|समय-समय पर|नियमित रूप से"
    static let hindiMonthly = "हर महीने|हर महीना|महीने में एक बार|मासिक"
    static let hindiWeekly = "हर हफ़्ते|हर हफ्ते|हर सप्ताह|साप्ताहिक"
    static let hindiYearly = "हर साल|हर वर्ष|सालाना|वार्षिक"

    private static func hindiWholeWord(_ words: String) -> String {
        #"(?<![\p{L}\p{M}])(?:"# + words + #")(?![\p{L}\p{M}])"#
    }

    private static let indianFactors: [(pattern: String, factor: Decimal)] = [
        (#"करो(?:ड\u093C?|\u095C)|crores?"#, 10_000_000), ("लाखों|लाख|lakhs?|lacs?", 100_000),
        (#"ह(?:ज\u093C?|\u095B)ार"#, 1_000), ("सौ", 100),
    ]

    static func indianScaled(
        _ value: ExactDecimal, at index: String.Index, in text: String
    ) -> (value: ExactDecimal, end: String.Index)? {
        var total = Decimal.zero
        var number = value.decimalValue
        var end = index
        var limit = Decimal.greatestFiniteMagnitude
        while let unit = indianUnit(in: text[end...], below: limit) {
            total += number * unit.factor
            end = unit.end
            limit = unit.factor
            guard let next = text[end...].prefixMatch(of: #/[ \u{00A0}]+([0-9]+(?:\.[0-9]+)?)/#),
                let following = Decimal(string: String(next.1), locale: Locale(identifier: "en_US_POSIX")),
                indianUnit(in: text[next.range.upperBound...], below: limit) != nil
            else { break }
            number = following
            end = next.range.upperBound
        }
        guard end > index, let scaled = ExactDecimal(exactly: "\(total)") else { return nil }
        return (scaled, end)
    }

    private static func indianUnit(in rest: Substring, below limit: Decimal) -> (factor: Decimal, end: String.Index)? {
        let tail = String(rest.prefix(16))
        for (pattern, factor) in indianFactors where factor < limit {
            let whole = #"^[ \u00A0]?(?:"# + pattern + #")(?![\p{L}\p{M}])"#
            guard
                let match = regex(whole, caseInsensitive: true).firstMatch(
                    in: tail, range: NSRange(tail.startIndex..., in: tail)),
                let range = Range(match.range, in: tail)
            else { continue }
            let length = tail.unicodeScalars.distance(from: tail.startIndex, to: range.upperBound)
            return (factor, rest.unicodeScalars.index(rest.startIndex, offsetBy: length))
        }
        return nil
    }

    static func isIndianGrouping(_ groups: [Substring]) -> Bool {
        guard groups.count >= 3, let first = groups.first, let last = groups.last else { return false }
        return (1...2).contains(first.count) && last.count == 3
            && groups.dropFirst().dropLast().allSatisfy { $0.count == 2 }
    }

    private static let hindiMonths = [
        "जनवरी", #"(?:फ\u093C?|\u095E)रवरी"#, "मार्च", "अप्रैल", "मई", "जून", "जुलाई", "अगस्त", "(?:सितंबर|सितम्बर)",
        "(?:अक्टूबर|अक्तूबर)", "(?:नवंबर|नवम्बर)", "(?:दिसंबर|दिसम्बर)",
    ]

    private static let hindiFuture =
        #"(?:[ूऊ][ँं]ग[ाी]|(?:ए|े)(?:ग[ाी]|[ँं]गे)|ओगे|होगा|होगी|होंगे|देना है|देने हैं|भरना है|करना है|"#
        + #"चुकाना है|आने वाल[ेा]|अगल[ेा])(?![\p{L}\p{M}])"#

    static func addHindiDates(_ add: DateRule, text: String) {
        let months = hindiMonths.joined(separator: "|")
        add(#"(?<!\d)(\d{1,2})\s+("# + months + #")(?![\p{L}\p{M}])(?:,?\s+(\d{4})(?!\d))?"#) { parts, today in
            guard
                let month = hindiMonths.firstIndex(where: { matches("^(?:\($0))$", in: parts[2]) }),
                let day = Int(NativeEastAsianText.halfwidth(parts[1]))
            else { return nil }
            if let year = Int(NativeEastAsianText.halfwidth(parts[3])) {
                return FinancialDate(checkedYear: year, month: month + 1, day: day)
            }
            let date = FinancialDate(checkedYear: today.year, month: month + 1, day: day)
            if let date, date <= today || matches(hindiFuture, in: text) { return date }
            return FinancialDate(checkedYear: today.year - 1, month: month + 1, day: day)
        }
        let direction = matches(hindiFuture, in: text) ? 1 : -1
        for (word, days) in [("आज", 0), ("परसों", 2 * direction), ("कल", direction)] {
            add(hindiWholeWord(word)) { _, today in shifted(today, days: days) }
        }
    }
}
