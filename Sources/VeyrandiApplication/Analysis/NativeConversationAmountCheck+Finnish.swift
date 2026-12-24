extension NativeConversationAmountCheck {
    static let finnishWords = NativeAmountWords(
        exact: ["euroa", "kruunua"],
        parts: ["tuhat", "miljoona"],
        numbers: ["kaksi", "kaksikymmentä", "sata"],
        counted: ["päivä": .day, "päivää": .day, "päivässä": .day])
}
