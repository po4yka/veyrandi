extension NativeConversationAmountCheck {
    static let danishWords = NativeAmountWords(
        exact: ["kr", "krone", "kroner"],
        parts: ["hundrede", "tusind", "million"],
        numbers: ["tyve", "tredive"],
        counted: ["dag": .day, "dage": .day])
}
