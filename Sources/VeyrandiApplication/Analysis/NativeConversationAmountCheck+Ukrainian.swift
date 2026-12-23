extension NativeConversationAmountCheck {
    static let ukrainianWords = NativeAmountWords(
        exact: ["грн", "гривня", "гривні", "гривень", "гривнях", "копійок"],
        parts: ["тисяч", "мільйон", "мільярд"],
        numbers: ["двадцять", "тридцять", "сто", "двісті"],
        counted: ["день": .day, "дні": .day, "днів": .day, "днях": .day])
}
