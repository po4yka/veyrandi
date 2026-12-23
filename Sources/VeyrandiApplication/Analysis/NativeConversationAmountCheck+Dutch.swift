extension NativeConversationAmountCheck {
    static let dutchWords = NativeAmountWords(
        exact: ["gulden"],
        parts: ["honderd", "duizend", "miljoen", "miljard"],
        numbers: ["twee", "drie", "twintig", "dertig"],
        counted: ["dag": .day, "dagen": .day])
}
