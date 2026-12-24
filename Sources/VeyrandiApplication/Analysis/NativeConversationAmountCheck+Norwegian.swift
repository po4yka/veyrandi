extension NativeConversationAmountCheck {
    static let norwegianWords = NativeAmountWords(
        exact: ["kr", "krone", "kroner"],
        parts: ["hundre", "tusen", "million"],
        numbers: ["tjue", "tretti"],
        counted: ["dag": .day, "dager": .day])
}
