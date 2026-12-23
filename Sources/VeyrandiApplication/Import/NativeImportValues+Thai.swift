import Foundation

extension NativeImportValues {
    static func westernThaiDate(_ value: String) -> String {
        let named = #"^(\d{1,2})\s*("# + NativeThaiText.monthNames + #")\s*(?:พ\.ศ\.|ค\.ศ\.)?\s*(\d{4}|\d{2})$"#
        let numbered = #"^(\d{1,2})([/.\-])(\d{1,2})\2((?:24|25)\d{2}|[67]\d)$"#
        let yearFirst = #"^((?:24|25)\d{2})([/.\-].*)$"#
        if let parts = groups(named, in: value),
            let month = NativeThaiText.month(parts[2]),
            let year = NativeThaiText.year(parts[3])
        {
            return "\(year)/\(month)/\(parts[1])"
        }
        if let parts = groups(numbered, in: value), let year = NativeThaiText.year(parts[4]) {
            let separator = parts[2] == "." ? "." : "/"
            return [parts[1], parts[3], String(year)].joined(separator: separator)
        }
        if let parts = groups(yearFirst, in: value), let year = NativeThaiText.year(parts[1]) {
            return "\(year)\(parts[2])"
        }
        return value
    }

    private static func groups(_ pattern: String, in text: String) -> [String]? {
        let regex = NativeCaptureParser.regex(pattern)
        guard let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (0..<match.numberOfRanges).map { Range(match.range(at: $0), in: text).map { String(text[$0]) } ?? "" }
    }
}
