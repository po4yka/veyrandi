public enum NativeNameMask {
    public static let mark: Character = "•"

    public static func name(_ text: String, hidden: Bool) -> String {
        hidden ? masked(text) : text
    }

    public static func note(_ text: String?, hidden: Bool) -> String? {
        guard !hidden, let text, !text.isEmpty else { return nil }
        return text
    }

    public static func masked(_ text: String) -> String {
        let characters: [Character] = Array(text)
        var masked: [Bool] = characters.indices.map { index in
            characters[index].isNumber || (separators.contains(characters[index]) && between(characters, index))
                || (decimalMarks.contains(characters[index]) && beforeDigit(characters, index))
        }
        var changed: Bool = true
        while changed {
            changed = false
            for index in characters.indices where !masked[index] && isSign(characters[index]) {
                let before: Bool = index > 0 && masked[index - 1]
                let after: Bool = index + 1 < characters.count && masked[index + 1]
                if before || after { masked[index] = true; changed = true }
            }
        }
        return String(characters.indices.map { masked[$0] ? mark : characters[$0] })
    }

    private static let separators: Set<Character> = [
        ".", ",", "'", "’", "_", "/", ":", " ", "\u{00A0}", "\u{202F}", "\u{2009}", "\u{066B}", "\u{066C}",
    ]
    private static let decimalMarks: Set<Character> = [".", ",", "\u{066B}"]
    private static let signs: Set<Character> = ["+", "-", "−", "–", "%", "‰", "±", "#", "№"]

    private static func isSign(_ character: Character) -> Bool {
        signs.contains(character) || character.isCurrencySymbol
    }

    private static func beforeDigit(_ characters: [Character], _ index: Int) -> Bool {
        index + 1 < characters.count && characters[index + 1].isNumber
    }

    private static func between(_ characters: [Character], _ index: Int) -> Bool {
        index > 0 && index + 1 < characters.count && characters[index - 1].isNumber && characters[index + 1].isNumber
    }
}
