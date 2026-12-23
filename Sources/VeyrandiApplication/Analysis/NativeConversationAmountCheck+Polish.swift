extension NativeConversationAmountCheck {
    static let polishWords = NativeAmountWords(
        exact: ["zł", "złoty", "złote", "złotych", "groszy"],
        parts: ["tysiąc", "tysięc", "milion"],
        numbers: ["dwa", "trzy", "dwadzieścia", "sto", "dwieście"],
        counted: ["dzień": .day, "dni": .day, "dniach": .day])
}
