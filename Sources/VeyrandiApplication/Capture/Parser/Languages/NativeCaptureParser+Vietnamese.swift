import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    private static let vietnameseScales: [String: Decimal] = [
        "k": 1_000, "nghìn": 1_000, "nghin": 1_000, "ngàn": 1_000, "ngan": 1_000, "triệu": 1_000_000,
        "trieu": 1_000_000, "tr": 1_000_000, "tỷ": 1_000_000_000, "tỉ": 1_000_000_000, "ty": 1_000_000_000,
    ]
    private static let vietnameseScaleWords = "nghìn|nghin|ngàn|ngan|triệu|trieu|tỷ|tỉ|ty|tr|k"
    private static let vietnameseGroup =
        #"[ \u00A0]?(\d+(?:[.,]\d+)*)[ \u00A0]?("# + vietnameseScaleWords + #")(?!\p{L})"#

    static func isVietnamese(_ text: String, reading: Reading) -> Bool {
        reading.language == "vi" || reading.homeCurrency == "VND" || matches(#"\d ?(?:nghìn|ngàn|triệu|tỷ)"#, in: text)
    }

    static func vietnameseAmounts(
        in text: String, excluding excluded: [Range<String.Index>], reading: Reading
    ) -> [AmountMatch] {
        guard isVietnamese(text, reading: reading) else { return [] }
        let first = regex(#"(?<![\p{L}\d.,])(?=\d)"# + vietnameseGroup, caseInsensitive: true)
        let next = regex(vietnameseGroup, caseInsensitive: true)
        let tail = regex(#"(?:(\d{1,3})(?![\d\p{L}.,])| (?:rưỡi|ruoi)(?!\p{L}))"#, caseInsensitive: true)
        let currency = regex(
            #"[ \u00A0]?(?:(đô la|đô|usd)|đồng|dong|vnđ|vnd|đ|₫)(?!\p{L})"#, caseInsensitive: true)
        var result: [AmountMatch] = []
        for match in first.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let range = Range(match.range, in: text),
                !excluded.contains(where: { $0.overlaps(range) }),
                result.last.map({ $0.range.upperBound <= range.lowerBound }) ?? true,
                var group = vietnameseGroupValue(match, in: text, reading: reading)
            else { continue }
            var total = group.value
            var end = range.upperBound
            func anchored(_ expression: NSRegularExpression) -> NSTextCheckingResult? {
                expression.firstMatch(in: text, options: .anchored, range: NSRange(end..., in: text))
            }
            while let more = anchored(next), let found = vietnameseGroupValue(more, in: text, reading: reading),
                found.scale < group.scale, let span = Range(more.range, in: text)
            {
                total += found.value
                group = found
                end = span.upperBound
            }
            if let rest = anchored(tail), let span = Range(rest.range, in: text) {
                if let digits = Range(rest.range(at: 1), in: text) {
                    let written = text[digits]
                    if let number = Decimal(string: String(written)) {
                        total += number * group.scale / pow(10, written.count)
                        end = span.upperBound
                    }
                } else {
                    total += group.scale / 2
                    end = span.upperBound
                }
            }
            var code: String?
            if let named = anchored(currency), let span = Range(named.range, in: text) {
                code = named.range(at: 1).location == NSNotFound ? "VND" : "USD"
                end = span.upperBound
            }
            guard let value = ExactDecimal(exactly: "\(total)") else { continue }
            result.append(.init(range: range.lowerBound..<end, value: value, currencyCode: code))
        }
        return result
    }

    private static func vietnameseGroupValue(
        _ match: NSTextCheckingResult, in text: String, reading: Reading
    ) -> (value: Decimal, scale: Decimal)? {
        guard let number = Range(match.range(at: 1), in: text), let unit = Range(match.range(at: 2), in: text),
            let scale = vietnameseScales[text[unit].lowercased()],
            let canonical = canonicalNumber(String(text[number]), decimalSeparator: reading.decimalSeparator),
            let value = ExactDecimal(exactly: canonical)
        else { return nil }
        return (value.decimalValue * scale, scale)
    }

    static func vietnameseNonAmounts(in text: String, reading: Reading) -> [Range<String.Index>] {
        guard isVietnamese(text, reading: reading) else { return [] }
        let end = #"(?![\d.,\p{L}]| ?(?:"# + vietnameseScaleWords + #"|đ|₫|vnd|vnđ|đồng)(?!\p{L}))"#
        let periods = regex(
            #"(?<!\p{L})(?:(?:tháng|thang|thg) ?(?:1[0-2]|0?[1-9])|(?:năm|nam|quý) ?(?:(?:19|20)\d{2}|[1-4]))"# + end,
            caseInsensitive: true)
        return periods.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
            Range($0.range, in: text)
        }
    }

    static func addVietnameseDates(_ add: DateRule, reading: Reading) {
        let notAmount = #"(?!\d|[.,]\d| ?(?:"# + vietnameseScaleWords + #")(?!\p{L}))"#
        add(
            #"(?<![\p{L}\d.,/])(?:(?:ngày|ngay|hôm) )?(\d{1,2}) ?(?:tháng|thang|thg) ?(\d{1,2})"#
                + #"(?:,? (?:(?:năm|nam) )?((?:19|20)\d{2}))?"# + notAmount
        ) { parts, today in
            vietnameseDay(parts[1], parts[2], parts[3], today: today)
        }
        add(#"(?<!\p{L})(?:ngày|ngay|hôm) (\d{1,2})/(\d{1,2})(?:/(\d{4}|\d{2}))?(?![\d/])"#) { parts, today in
            vietnameseDay(parts[1], parts[2], parts[3], today: today)
        }
        if reading.language == "vi" || reading.homeCurrency == "VND" {
            add(
                #"(?<![\d/.,])(?!24/7(?!\d)|1/2(?!\d))(\d{1,2})/(\d{1,2})"#
                    + #"(?![\d/]|[.,]\d| ?(?:kg|cân|lít|lạng)(?!\p{L}))"#
            ) { parts, today in
                vietnameseDay(parts[1], parts[2], "", today: today)
            }
        }
        let relative = [
            ("hôm nay|hom nay|sáng nay|trưa nay|chiều nay|tối nay", 0),
            ("hôm qua|hom qua|sáng qua|trưa qua|chiều qua|tối qua", -1), ("hôm kia|hom kia", -2),
            ("ngày mai|ngay mai", 1),
        ]
        for (words, days) in relative {
            add(#"(?<!\p{L})(?:"# + words + #")(?!\p{L})"#) { _, today in shifted(today, days: days) }
        }
    }

    private static func vietnameseDay(
        _ dayText: String, _ month: String, _ year: String, today: FinancialDate
    ) -> FinancialDate? {
        if !year.isEmpty { return day(year.count == 2 ? "20" + year : year, month, dayText) }
        if let date = day(String(today.year), month, dayText), date <= today { return date }
        return day(String(today.year - 1), month, dayText)
    }
}
