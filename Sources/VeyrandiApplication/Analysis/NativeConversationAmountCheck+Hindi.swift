extension NativeConversationAmountCheck {
    static let hindiWords = NativeAmountWords(
        exact: ["रुपये", "रुपए", "रुपया", "डॉलर"],
        parts: ["हज़ार", "हजार", "लाख", "करोड़"],
        numbers: ["बीस", "तीस", "पचास", "सौ"],
        counted: ["दिन": .day, "दिनों": .day])
}
