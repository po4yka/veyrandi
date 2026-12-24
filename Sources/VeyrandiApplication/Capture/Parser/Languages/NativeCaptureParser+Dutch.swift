import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static func dutchScaled(
        _ amount: (value: ExactDecimal, end: String.Index), in text: String
    ) -> (value: ExactDecimal, end: String.Index) {
        let pattern = #/[ \u{00A0}]?(?:(duizend)|(miljoen|mln\.?)|(miljard|mld\.?))(?!\p{L})/#.ignoresCase()
        guard let match = text[amount.end...].prefixMatch(of: pattern) else { return amount }
        let factor: Decimal = match.1 != nil ? 1_000 : match.2 != nil ? 1_000_000 : 1_000_000_000
        guard let value = ExactDecimal(exactly: "\(amount.value.decimalValue * factor)") else { return amount }
        return (value, match.range.upperBound)
    }
}
