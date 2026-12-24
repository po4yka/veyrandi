extension NativeConversationAmountCheck {
    static let hebrewWords = NativeAmountWords(
        exact: prefixed([
            "שקל", "שקלים", "שקלי", "אגורה", "אגורות", "אירו", "יורו", "פאונד", "סנט", "סנטים", "פרנק", "פרנקים",
        ]).subtracting(["משקל", "ומשקל", "משקלים", "ומשקלים"]),
        parts: ["דולר", "שטרלינג", "מיליון", "מיליארד"],
        numbers: prefixed([
            "שניים", "שתיים", "שתי", "שלוש", "שלושה", "שלושת", "ארבע", "ארבעה", "ארבעת", "חמש", "חמישה", "חמשת",
            "שש", "שישה", "ששת", "שבע", "שבעה", "שבעת", "שמונה", "שמונת", "תשע", "תשעה", "תשעת", "עשר", "עשרה",
            "עשרת", "עשרים", "שלושים", "ארבעים", "חמישים", "שישים", "שבעים", "שמונים", "תשעים", "מאה", "מאתיים",
            "מאות", "אלף", "אלפיים", "אלפים", "אלפי", "עשרות", "חמשה", "ששה", "ששים", "שלשה", "מאתים", "תריסר",
        ]).union(["אפס", "ואפס"]).subtracting([
            "מאלף", "ומאלף", "מאלפים", "ומאלפים", "משש", "מעשר", "ומעשר", "מעשרות", "ומעשרות", "העשרה", "והעשרה",
        ]),
        counted: hebrewCounted)

    static let hebrewMonths = prefixed([
        "ינואר", "פברואר", "מרץ", "מרס", "אפריל", "מאי", "יוני", "יולי", "אוגוסט", "ספטמבר", "אוקטובר", "נובמבר",
        "דצמבר",
    ])

    static let hebrewYearLeads = prefixed(["שנת", "מאז"])

    static func followsHebrewYearPrefix(_ before: Substring) -> Bool {
        ["ב-", "ב־", "מ-", "מ־"].contains { before.hasSuffix($0) }
    }

    private static let hebrewCounted: [String: Counted] = [
        (Counted.day, ["יום", "ימים"]), (.week, ["שבוע", "שבועות"]), (.month, ["חודש", "חודשים"]),
        (.year, ["שנה", "שנים"]), (.hour, ["שעה", "שעות"]),
        (
            .record,
            [
                "רשומה", "רשומות", "עסקה", "עסקאות", "תשלום", "תשלומים", "רכישה", "רכישות", "חיוב", "חיובים",
                "פעם", "פעמים",
            ]
        ),
        (.category, ["קטגוריה", "קטגוריות"]), (.account, ["חשבון", "חשבונות"]), (.subscription, ["מינוי", "מינויים"]),
        (.budget, ["תקציב", "תקציבים"]), (.plan, ["תוכנית", "תוכניות"]),
    ].reduce(into: [:]) { result, entry in
        for word in entry.1 { (result[word], result["ה" + word]) = (entry.0, entry.0) }
    }

    private static func prefixed(_ words: [String]) -> Set<String> {
        let prefixes = [
            "", "ו", "ה", "ב", "ל", "מ", "ש", "כ", "וב", "ול", "ומ", "וה", "שה", "שב", "מה", "כש", "בכ", "לכ", "מכ",
            "וכ", "שכ",
        ]
        return Set(prefixes.flatMap { prefix in words.map { prefix + $0 } })
    }
}
