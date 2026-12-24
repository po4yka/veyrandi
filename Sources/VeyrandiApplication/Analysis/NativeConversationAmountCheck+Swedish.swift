extension NativeConversationAmountCheck {
    static let swedishWords = NativeAmountWords(
        exact: ["kr", "krona", "kronor"],
        parts: ["hundra", "tusen", "miljon", "miljard"],
        numbers: ["två", "tjugo", "trettio"],
        counted: ["dag": .day, "dagar": .day])
}
