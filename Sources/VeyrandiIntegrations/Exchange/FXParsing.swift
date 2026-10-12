import Foundation
public import VeyrandiCore

public enum FXDateText {
    public static func string(_ date: FinancialDate) -> String {
        String(format: "%04d-%02d-%02d", date.year, date.month, date.day)
    }
    public static func parse(_ text: String) throws -> FinancialDate {
        let date = "[0-9]{4}-[0-9]{2}-[0-9]{2}"
        let time = #"T[0-9]{2}:[0-9]{2}(:[0-9]{2}(\.[0-9]+)?)?(Z|[+-][0-9]{2}:?[0-9]{2})?"#
        guard text.range(of: "^\(date)(\(time))?\\z", options: .regularExpression) != nil else {
            throw FXError.invalidResponse
        }
        let parts = String(text.prefix(10)).split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { throw FXError.invalidResponse }
        return try FinancialDate(year: parts[0], month: parts[1], day: parts[2])
    }
    static func day(_ instant: Date) throws -> FinancialDate {
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let parts = calendar.dateComponents([.year, .month, .day], from: instant)
        guard let year = parts.year, let month = parts.month, let day = parts.day else { throw FXError.invalidResponse }
        return try FinancialDate(year: year, month: month, day: day)
    }
    static func timestamp(_ text: String) throws -> Date {
        let format = ISO8601DateFormatter()
        format.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let value = format.date(from: text) { return value }
        format.formatOptions = [.withInternetDateTime]
        guard let value = format.date(from: text) else { throw FXError.invalidResponse }; return value
    }
}

enum FXNumeric {
    /// Reads a decimal token: plain digits with an optional fraction, optionally with an exponent. The decimal comma
    /// (`80,5`) is read only when the source writes it, which is the Bank of Russia.
    static func decimal(_ text: String, decimalComma: Bool = false) throws -> ExactDecimal {
        if decimalComma, text.range(of: #"^[0-9]+,[0-9]+\z"#, options: .regularExpression) != nil {
            return try ExactDecimal(text.replacingOccurrences(of: ",", with: "."))
        }
        guard text.range(of: #"^-?[0-9]+(\.[0-9]+)?[eE][+-]?[0-9]+\z"#, options: .regularExpression) != nil else {
            return try ExactDecimal(text)
        }
        let parts = text.lowercased().split(separator: "e", omittingEmptySubsequences: false)
        guard let exponent = Int(parts[1]), (-128...128).contains(exponent) else { throw FXError.invalidResponse }
        let negative = parts[0].hasPrefix("-")
        let mantissa = String(parts[0]).replacingOccurrences(of: "-", with: "")
        let pieces = mantissa.split(separator: ".", omittingEmptySubsequences: false)
        let digits = pieces.joined()
        let shift = (pieces.first?.count ?? 0) + exponent
        let value: String
        if shift <= 0 {
            value = "0." + String(repeating: "0", count: -shift) + digits
        } else if shift >= digits.count {
            value = digits + String(repeating: "0", count: shift - digits.count)
        } else {
            value = String(digits.prefix(shift)) + "." + String(digits.dropFirst(shift))
        }
        return try ExactDecimal((negative ? "-" : "") + value)
    }
}
