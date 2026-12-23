import Foundation

enum NativeEastAsianText {
    static func halfwidth(_ text: String) -> String {
        var result = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0x3000: result.append(" ")
            case 0xFF04, 0xFF05, 0xFF0D...0xFF1A, 0xFF21...0xFF3A, 0xFF41...0xFF5A:
                result.append(Unicode.Scalar(scalar.value - 0xFEE0) ?? scalar)
            default: result.append(scalar)
            }
        }
        return String(result)
    }

    static func isUnspaced(_ character: Character) -> Bool {
        character.unicodeScalars.first.map { scalar in
            scalar.properties.isIdeographic || (0x3041...0x30FF).contains(scalar.value)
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
