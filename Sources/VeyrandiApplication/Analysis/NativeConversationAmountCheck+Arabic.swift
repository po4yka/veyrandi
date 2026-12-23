extension NativeConversationAmountCheck {
    static let arabicWords = NativeAmountWords(
        exact: ["ريال", "درهم", "دينار", "جنيه", "يورو"],
        parts: ["دولار", "مليون", "مليار"],
        numbers: ["عشرون", "عشرين", "ثلاثون", "ثلاثين", "مئة", "مائة", "ألف"],
        counted: ["يوم": .day, "أيام": .day])
}
