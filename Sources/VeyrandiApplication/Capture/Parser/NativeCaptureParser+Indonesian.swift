import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    private static let indonesianFactors: [String: Decimal] = [
        "k": 1_000, "rb": 1_000, "ribu": 1_000, "jt": 1_000_000, "juta": 1_000_000, "miliar": 1_000_000_000,
        "milyar": 1_000_000_000, "triliun": 1_000_000_000_000,
    ]

    static func indonesianScaled(
        _ value: ExactDecimal, after index: String.Index, in text: String, language: String?
    ) -> (value: ExactDecimal, end: String.Index)? {
        let attached = language == "id" ? "k|" : ""
        let pattern = "^(?:" + attached + #"[ \u00A0]?(?:rb|ribu|jt|juta|miliar|milyar|triliun))(?!\p{L})"#
        let tail = text[index...]
        guard let range = tail.range(of: pattern, options: [.regularExpression, .caseInsensitive]),
            let factor = indonesianFactors[tail[range].filter(\.isLetter).lowercased()]
        else { return nil }
        return ExactDecimal(exactly: "\(value.decimalValue * factor)").map { ($0, range.upperBound) }
    }
}
