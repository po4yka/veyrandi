import Foundation

enum NativeEastAsianText {
    static func halfwidth(_ text: String) -> String {
        var result = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0x0966...0x096F: result.append(Unicode.Scalar(scalar.value - 0x0936) ?? scalar)
            case 0xFFE5: result.append("\u{00A5}")
            case 0xFF04, 0xFF05, 0xFF0B, 0xFF0D...0xFF19, 0xFF21...0xFF3A, 0xFF41...0xFF5A:
                result.append(Unicode.Scalar(scalar.value - 0xFEE0) ?? scalar)
            case 0x0E50...0x0E59: result.append(Unicode.Scalar(scalar.value - 0x0E20) ?? scalar)
            default: result.append(scalar)
            }
        }
        return NativeArabicText.westernDigits(String(result))
            .replacingOccurrences(
                of: "(?<=[0-9])\u{FF0C}(?=[0-9]{3}(?![0-9]))", with: ",", options: .regularExpression
            )
            .replacingOccurrences(of: "(?<=[0-9])\u{FF1A}(?=[0-9])", with: ":", options: .regularExpression)
    }

    static func isUnspaced(_ character: Character) -> Bool {
        character.unicodeScalars.first.map { scalar in
            scalar.properties.isIdeographic || (0x3041...0x30FF).contains(scalar.value)
                || (0xFF66...0xFF9F).contains(scalar.value) || NativeThaiText.isThai(scalar)
        } ?? false
    }

    static func joinsWords(_ character: Character?) -> Bool {
        guard let character else { return false }
        return character.isLetter && !isUnspaced(character)
    }

    static func year(_ digits: String) -> Int? {
        Int(digits).map { $0 < 1000 ? $0 + 1911 : $0 }
    }
}
