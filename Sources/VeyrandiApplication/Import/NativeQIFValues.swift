import Foundation

extension NativeQIFReader {
    /// QIF dates are month first: `1/5'26`, `01/05/2026`, `1-5-26`. A first part above 12 is a day, as in
    /// `25/1/2026`. A two-digit year after an apostrophe or below 70 is in the 2000s. The result is `yyyy-MM-dd`;
    /// text that is not a date stays as read, so the map step marks the row failed.
    static func date(_ value: String) -> String {
        let text = value.replacingOccurrences(of: " ", with: "")
        let apostrophe = text.contains("'")
        let parts = text.split(whereSeparator: { "/-.'".contains($0) }).compactMap { Int($0) }
        guard parts.count == 3 else { return value }
        var (month, day, year) = (parts[0], parts[1], parts[2])
        if text.contains("."), !text.contains("/") { swap(&month, &day) }
        if parts[0] > 31 { (year, month, day) = (parts[0], parts[1], parts[2]) }
        if month > 12, day <= 12 { swap(&month, &day) }
        if year < 100 { year += apostrophe || year < 70 ? 2000 : 1900 }
        guard (1...12).contains(month), (1...31).contains(day) else { return value }
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    /// With both separators, the last one is the decimal mark: `1,234.56` and `1.234,56` are `1234.56`. A lone comma
    /// is a group mark only before groups of three digits (`1,234`); otherwise it is a decimal comma (`1,5`).
    static func amount(_ value: String) -> String {
        let text = value.replacingOccurrences(of: " ", with: "")
        guard let comma = text.lastIndex(of: ",") else { return text }
        if let stop = text.lastIndex(of: ".") {
            return comma > stop
                ? text.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
                : text.replacingOccurrences(of: ",", with: "")
        }
        let grouped = text.range(of: #"^[-+(]?\d{1,3}(,\d{3})+\)?$"#, options: .regularExpression) != nil
        return grouped ? text.replacingOccurrences(of: ",", with: "") : text.replacingOccurrences(of: ",", with: ".")
    }
}
