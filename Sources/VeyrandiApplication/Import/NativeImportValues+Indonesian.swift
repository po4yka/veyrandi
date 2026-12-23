import Foundation

extension NativeImportValues {
    private static let indonesianMonths = [
        "januari", "februari", "maret", "april", "mei", "juni", "juli", "agustus", "september", "oktober", "november",
        "desember",
    ]

    static func indonesianAmount(_ text: String) -> String {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacing(#/(?i)\b(?:rp\.?|idr)\s*/#, with: "")
            .replacing(#/,-$/#, with: "")
        guard let mark = value.firstMatch(of: #/(?i)\s*(?<![a-z])(db|cr)$/#) else { return value }
        let debit = mark.1.lowercased() == "db"
        value.removeSubrange(mark.range)
        return debit ? "-" + value : value
    }

    static func hasIndonesianGroups(_ text: String) -> Bool {
        text.contains(#/\d\.\d{3}\.\d{3}|(?i)\brp\.?\s*\d{1,3}\.\d{3}/#)
    }

    static func indonesianDate(_ text: String) -> String? {
        let numeric = text.wholeMatch(of: #/(\d{1,2})-(\d{1,2})-(\d{4})/#)
        if let numeric { return "\(numeric.3)-\(numeric.2)-\(numeric.1)" }
        guard let match = text.wholeMatch(of: #/(\d{1,2})[ -](\p{L}{3,9})[ -](\d{4})/#) else { return nil }
        let word = match.2.lowercased()
        let index =
            ["agt", "ags"].contains(word) ? 7 : indonesianMonths.firstIndex { $0.hasPrefix(word) }
        return index.map { "\(match.3)-\($0 + 1)-\(match.1)" }
    }
}
