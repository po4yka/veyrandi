import Foundation

public enum DomainText {
    /// Returns the trimmed text, or nil when it is empty, too long, or holds a control or format scalar.
    public static func label(_ text: String, maximumLength: Int) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= maximumLength else { return nil }
        let hidden = trimmed.unicodeScalars.contains {
            $0.properties.generalCategory == .control || $0.properties.generalCategory == .format
        }
        return hidden ? nil : trimmed
    }
}
