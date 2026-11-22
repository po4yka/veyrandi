import Foundation
public import VeyrandiCore

/// Exact parsing of imported cells. A cell either parses with the chosen convention or the row fails; nothing is
/// guessed per row.
public enum NativeImportValues {
    /// A signed exact amount. The other separator is a group separator; spaces, apostrophes, a leading plus sign,
    /// a trailing minus sign, and accounting parentheses are accepted. Letters and currency symbols fail.
    public static func amount(_ text: String, decimalSeparator: String) throws -> ExactDecimal {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var negative = false
        if value.hasPrefix("("), value.hasSuffix(")") {
            value = String(value.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
            // Accounting parentheses already mean negative; a sign inside them is ambiguous, so the row fails.
            guard !value.hasPrefix("-"), !value.hasPrefix("−"), !value.hasPrefix("+"), !value.hasSuffix("-") else {
                throw DomainValidationError.invalidValue("import amount")
            }
            negative = true
        }
        var signs = 0
        if value.hasSuffix("-") { negative.toggle(); value.removeLast(); signs += 1 }
        if value.hasPrefix("-") || value.hasPrefix("−") {
            negative.toggle(); value.removeFirst(); signs += 1
        } else if value.hasPrefix("+") {
            value.removeFirst(); signs += 1
        }
        // Two signs are ambiguous, so the row fails.
        guard signs <= 1 else { throw DomainValidationError.invalidValue("import amount") }
        let punctuationGroup = decimalSeparator == "," ? "." : ","
        let parts = value.components(separatedBy: decimalSeparator)
        let whole = (parts.first ?? "")
            .replacingOccurrences(of: "\u{00A0}", with: " ")
            .replacingOccurrences(of: "\u{202F}", with: " ")
        let marks = [punctuationGroup, " ", "'"].filter { whole.contains($0) }
        let groups = marks.first.map { whole.components(separatedBy: $0) } ?? [whole]
        guard (1...2).contains(parts.count), marks.count <= 1,
            groups.count == 1 || ((1...3).contains(groups[0].count) && groups.dropFirst().allSatisfy { $0.count == 3 })
        else { throw DomainValidationError.invalidValue("import amount") }
        let integer = groups.joined()
        guard !integer.isEmpty || parts.count == 2,
            (integer + parts.dropFirst().joined()).allSatisfy({ $0.isASCII && $0.isNumber }),
            !(parts.count == 2 && parts[1].isEmpty)
        else { throw DomainValidationError.invalidValue("import amount") }
        let canonical = (integer.isEmpty ? "0" : integer) + (parts.count == 2 ? "." + parts[1] : "")
        let decimal = try ExactDecimal(canonical)
        return negative ? try decimal.negated() : decimal
    }

    /// A strict calendar date in the chosen pattern; the formatter is not lenient, so `31.02.2026` fails.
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
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        guard let date = formatter.date(from: value), let calendar = formatter.calendar else { return nil }
        let parts = calendar.dateComponents(in: formatter.timeZone, from: date)
        guard let year = parts.year, let month = parts.month, let day = parts.day, (1900...2200).contains(year)
        else { return nil }
        return try? FinancialDate(year: year, month: month, day: day)
    }

    /// Every date pattern that reads every filled cell, in the order of the map step. The formatter takes any
    /// separator, so `03/04/2026` also fits `dd.MM.yyyy`.
    public static func dateFormats(for values: [String]) -> [String] {
        let filled = values.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !filled.isEmpty else { return [] }
        return ImportMapping.dateFormats.filter { format in
            let formatter = formatter(format)
            return filled.allSatisfy { date($0, formatter: formatter) != nil }
        }
    }

    /// The decimal separator that the amount cells show. In a cell with both marks the last one is decimal; a lone
    /// comma with one or two digits after it is decimal. A full stop wins a tie.
    public static func decimalSeparator(for values: [String]) -> String {
        var commas = 0
        var stops = 0
        for value in values.map({ $0.trimmingCharacters(in: .whitespacesAndNewlines) }) {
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

    /// Emoji are removed from imported names and notes; the app draws no imported emoji (DESIGN.md section 2).
    public static func plain(_ text: String) -> String {
        let scalars = text.unicodeScalars.filter { scalar in
            let properties = scalar.properties
            let emoji = properties.isEmojiPresentation || (properties.isEmoji && scalar.value > 0x238C)
            return !emoji && scalar.value != 0xFE0F && scalar.value != 0x200D
        }
        return String(String.UnicodeScalarView(scalars)).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// A catalog or account name: plain text, at most 80 characters, or nil when nothing is left.
    public static func name(_ text: String, maximumLength: Int = 80) -> String? {
        let value = String(plain(text).prefix(maximumLength))
        return DomainText.label(value, maximumLength: maximumLength)
    }

    /// `Food:Groceries`, `Food > Groceries`, and `Food / Groceries` name a group and a category.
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

    static func key(_ text: String) -> String {
        plain(text).folding(
            options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
    }
}
