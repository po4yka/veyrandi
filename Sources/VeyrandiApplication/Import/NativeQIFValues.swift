import Foundation

extension NativeQIFReader {
    static func date(_ value: String, dayFirst: Bool = false) -> String {
        let text = value.replacingOccurrences(of: " ", with: "")
        let apostrophe = text.contains("'")
        let parts = text.split(whereSeparator: { "/-.'".contains($0) }).compactMap { Int($0) }
        guard parts.count == 3 else { return value }
        var (month, day, year) = (parts[0], parts[1], parts[2])
        if dayFirst || (text.contains(".") && !text.contains("/")) { swap(&month, &day) }
        if parts[0] > 31 { (year, month, day) = (parts[0], parts[1], parts[2]) }
        if year < 100 { year += apostrophe || year < 70 ? 2000 : 1900 }
        guard (1...12).contains(month), (1...31).contains(day) else { return value }
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    static func isDayFirst(_ value: String) -> Bool {
        let parts = value.split(whereSeparator: { "/-.' ".contains($0) }).compactMap { Int($0) }
        return parts.count == 3 && (13...31).contains(parts[0]) && (1...12).contains(parts[1])
    }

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
