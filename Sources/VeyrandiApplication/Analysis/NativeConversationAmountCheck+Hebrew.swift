extension NativeConversationAmountCheck {
    static let hebrewWords = NativeAmountWords(
        exact: ["שקל", "שקלים", "בשקלים"],
        parts: ["דולר", "מיליון", "מיליארד"],
        numbers: ["עשרים", "שלושים", "מאה", "אלף"],
        counted: ["יום": .day, "ימים": .day])
}
