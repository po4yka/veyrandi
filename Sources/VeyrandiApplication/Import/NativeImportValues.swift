import Foundation
public import VeyrandiCore

public enum NativeImportValues {
    public static func amount(_ text: String, decimalSeparator: String) throws -> ExactDecimal {
        var value = plainAmount(text)
        var negative = false
        if value.hasPrefix("("), value.hasSuffix(")") {
            value = String(value.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
            guard !value.hasPrefix("-"), !value.hasPrefix("−"), !value.hasPrefix("+"), !value.hasSuffix("-") else {
                throw DomainValidationError.invalidValue("import amount")
            }
            negative = true
        }
        let punctuationGroup = decimalSeparator == "," ? "." : ","
        value = value.replacing("٫", with: decimalSeparator).replacing("٬", with: punctuationGroup)
        var signs = 0
        if value.hasSuffix("-") { negative.toggle(); value.removeLast(); signs += 1 }
        if value.hasPrefix("-") || value.hasPrefix("−") {
            negative.toggle(); value.removeFirst(); signs += 1
        } else if value.hasPrefix("+") {
            value.removeFirst(); signs += 1
        }
        guard signs <= 1 else { throw DomainValidationError.invalidValue("import amount") }
        let parts = value.components(separatedBy: decimalSeparator)
        let whole = (parts.first ?? "")
            .replacingOccurrences(of: "\u{00A0}", with: " ")
            .replacingOccurrences(of: "\u{202F}", with: " ")
        let marks = [punctuationGroup, " ", "'"].filter { whole.contains($0) }
        let groups = marks.first.map { whole.components(separatedBy: $0) } ?? [whole]
        guard (1...2).contains(parts.count), marks.count <= 1,
            groups.count == 1 || ((1...3).contains(groups[0].count) && groups.dropFirst().allSatisfy { $0.count == 3 })
                || marks == [","] && NativeCaptureParser.isIndianGrouping(groups.map { $0[...] })
        else { throw DomainValidationError.invalidValue("import amount") }
        let integer = groups.joined()
        guard !integer.isEmpty || parts.count == 2,
            (integer + parts.dropFirst().joined()).allSatisfy({ $0.isASCII && $0.isNumber }),
            !(parts.count == 2 && parts[1].isEmpty)
        else { throw DomainValidationError.invalidValue("import amount") }
        let canonical = (integer.isEmpty ? "0" : integer) + (parts.count == 2 ? "." + parts[1] : "")
        let decimal = try ExactDecimal(canonical)
        return negative ? decimal.negated() : decimal
    }

    private static let dongMark = "(?i:₫|đ|vnđ|vnd)"
    private static let trailingDongMark = #"\s*"# + dongMark + #"(?=\s*[)\-]?\s*$)"#
    private static let indianRupeeMark = #"(?i)₹|(?<![a-z])INR(?![a-z])"#
    private static let kronaMark = #"(?i)(?<![a-z])kr(?![a-z])"#
    private static let trailingKronaMark = #"(?i)\s*(?<![a-z])(?:kr|SEK)\.?(?=\s*[)\-]?\s*$)"#
    private static let sekMark = #"(?i)(?<![a-z])SEK(?![a-z])"#
    private static let anyRupeeMark = #"(?i)(?<![a-z])Rs(?![a-z])\.?"#

    static func plainAmount(_ text: String) -> String {
        indonesianAmount(NativeEastAsianText.halfwidth(text))
            .replacing("\u{FF0B}", with: "+")
            .replacing("\u{FF0C}", with: ",")
            .replacing("\u{FF08}", with: "(")
            .replacing("\u{FF09}", with: ")")
            .replacing("\u{FFE5}", with: "")
            .replacing("¥", with: "")
            .replacingOccurrences(of: indianRupeeMark, with: "", options: .regularExpression)
            .replacingOccurrences(of: anyRupeeMark, with: "", options: .regularExpression)
            .replacing("▲", with: "-")
            .replacing("△", with: "-")
            .replacing(#/\s*(?:[円元]|บาท)(?=\s*[)\-]?\s*$)/#, with: "")
            .replacing("฿", with: "")
            .replacing(#/^(\s*[(\-−]?)\s*(?:₪|ש["״]ח|NIS)\s*/#) { $0.output.1 }
            .replacing(#/\s*(?:₪|ש["״]ח|NIS)(?=\s*[)\-]?\s*$)/#, with: "")
            .replacing(#/\s*(?:грн\.?|₴)(?=\s*[)\-]?\s*$)/#, with: "")
            .replacing(#/(?i)\s*(?:zł|PLN)(?=\s*[)\-]?\s*$)/#, with: "")
            .replacingOccurrences(of: trailingDongMark, with: "", options: .regularExpression)
            .replacingOccurrences(of: trailingKronaMark, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func marksFit(_ text: String, currency: Currency) -> Bool {
        if text.contains("₴") || text.contains("грн") { return currency.code == "UAH" }
        if text.range(of: dongMark, options: .regularExpression) != nil { return currency.code == "VND" }
        if text.range(of: indianRupeeMark, options: .regularExpression) != nil { return currency.code == "INR" }
        if text.range(of: anyRupeeMark, options: .regularExpression) != nil {
            return NativeCaptureParser.rupeeHomes.contains(currency.code)
        }
        if ["₪", "ש\"ח", "ש״ח", "NIS"].contains(where: text.contains) { return currency.code == "ILS" }
        if text.contains("円") { return currency.code == "JPY" }
        if text.range(of: sekMark, options: .regularExpression) != nil { return currency.code == "SEK" }
        if text.range(of: kronaMark, options: .regularExpression) != nil {
            return ["SEK", "NOK", "DKK", "ISK"].contains(currency.code)
        }
        if ["zł", "pln"].contains(where: text.lowercased().contains) { return currency.code == "PLN" }
        if text.contains("฿") || text.contains("บาท") { return currency.code == "THB" }
        if text.contains(where: "¥￥".contains) { return ["JPY", "CNY"].contains(currency.code) }
        return !text.contains("元") || ["CNY", "TWD"].contains(currency.code)
    }

    public static func date(_ text: String, format: String) -> FinancialDate? {
        date(text, formatter: formatter(format))
    }

    static func formatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.isLenient = false
        formatter.dateFormat = format
        return formatter
    }

    static func date(_ text: String, formatter: DateFormatter) -> FinancialDate? {
        let value = westernThaiDate(
            NativeEastAsianText.halfwidth(text).trimmingCharacters(in: .whitespacesAndNewlines))
        guard !value.isEmpty else { return nil }
        return parsed(value, formatter: formatter)
            ?? (westernDate(value) ?? indonesianDate(value)).flatMap { parsed($0, formatter: formatter) }
    }

    private static func parsed(_ value: String, formatter: DateFormatter) -> FinancialDate? {
        guard let date = formatter.date(from: value), let calendar = formatter.calendar else { return nil }
        let parts = calendar.dateComponents(in: formatter.timeZone, from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day, (1900...2200).contains(year)
        else { return nil }
        return FinancialDate(checkedYear: year, month: month, day: day)
    }

    private static func westernDate(_ value: String) -> String? {
        let named = #/(?:民國\s?)?(\d{3,4})\s?年\s?(\d{1,2})\s?月\s?(\d{1,2})\s?日?/#
        let minguo = #/(1\d{2})[\/.](\d{1,2})[\/.](\d{1,2})/#
        guard let match = value.wholeMatch(of: named) ?? value.wholeMatch(of: minguo),
            let year = NativeEastAsianText.year(String(match.1))
        else { return nil }
        return "\(year)/\(match.2)/\(match.3)"
    }

    public static func dateFormats(for values: [String]) -> [String] {
        let filled = values.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !filled.isEmpty else { return [] }
        let fitting = ImportMapping.dateFormats.filter { format in
            let formatter = formatter(format)
            return filled.allSatisfy { date($0, formatter: formatter) != nil }
        }
        guard let mark = filled[0].first(where: "-/.".contains) else { return fitting }
        return fitting.filter { $0.contains(mark) } + fitting.filter { !$0.contains(mark) }
    }

    public static func decimalSeparator(for values: [String]) -> String {
        if values.contains(where: hasIndonesianGroups) { return "," }
        var commas = 0
        var stops = 0
        for value in values.map(plainAmount) {
            let comma = value.lastIndex(of: ","), stop = value.lastIndex(of: ".")
            switch (comma, stop) {
            case (let comma?, let stop?): if comma > stop { commas += 1 } else { stops += 1 }
            case (_?, nil):
                if value.range(of: #",\d{1,2}\)?-?$"#, options: .regularExpression) != nil { commas += 1 }
            case (nil, _?): stops += 1
            case (nil, nil): break
            }
        }
        return commas > stops ? "," : "."
    }

    public static func plain(_ text: String) -> String {
        let scalars = text.unicodeScalars.filter { scalar in
            let properties = scalar.properties
            let emoji = properties.isEmojiPresentation || (properties.isEmoji && scalar.value > 0x238C)
            return !emoji && scalar.value != 0xFE0F && scalar.value != 0x200D
        }
        return String(String.UnicodeScalarView(scalars)).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    public static func name(_ text: String, maximumLength: Int = 80) -> String? {
        let value = String(plain(text).prefix(maximumLength))
        return DomainText.label(value, maximumLength: maximumLength)
    }

    public static func category(_ text: String) -> (group: String?, name: String)? {
        let value = plain(text)
        for separator in [">", ":", " / "] {
            let parts = value.components(separatedBy: separator).map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count >= 2, let last = parts.last, let lastName = name(last) {
                return (name(parts.dropLast().joined(separator: " ")), lastName)
            }
        }
        return name(value).map { (nil, $0) }
    }

    public static func key(_ text: String) -> String {
        String(String.UnicodeScalarView(plain(text).unicodeScalars.filter { !$0.properties.isBidiControl })).folding(
            options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX")
        )
        .replacingOccurrences(of: "ı", with: "i")
        .replacingOccurrences(of: "đ", with: "d")
    }
}
