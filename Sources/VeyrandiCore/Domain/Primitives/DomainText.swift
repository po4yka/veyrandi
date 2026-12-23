import Foundation

public enum DomainText {
    public static func label(_ text: String, maximumLength: Int) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= maximumLength else { return nil }
        let hidden = trimmed.unicodeScalars.contains {
            $0.properties.generalCategory == .control || $0.properties.generalCategory == .format
        }
        return hidden ? nil : trimmed
    }
}

extension StringProtocol {
    public var caseKey: String {
        replacingOccurrences(of: "İ", with: "i").lowercased().replacingOccurrences(of: "ı", with: "i")
    }

    public var searchKey: String {
        folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .replacingOccurrences(of: "ı", with: "i")
    }

    public var withSinglePeriods: String {
        guard contains("..") || contains(".\u{200F}.") else { return String(self) }
        return replacingOccurrences(
            of: "(?<!\\.)\\.(\\x{200F}?)\\.(?=\\s|$)", with: ".$1", options: .regularExpression)
    }

    public func containsInSearch(_ term: some StringProtocol) -> Bool {
        searchKey.range(of: term.searchKey) != nil
    }
}
