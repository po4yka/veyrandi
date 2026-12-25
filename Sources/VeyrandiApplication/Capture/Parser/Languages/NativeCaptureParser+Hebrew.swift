import Foundation
import VeyrandiCore

enum NativeHebrewText {
    static let totalWords = #"סה["״]כ|סך הכו?ל|(?<!אחרון )לתשלום(?! (?:עד|מס))"#
    static let summaryWords = "הוצאות|הכנסות|יתרה|זמין"
    static let balanceWords = "יתרה|יתרת"
    static let invoiceWords = "לתשלום עד|מועד תשלום|מועד אחרון לתשלום|תאריך אחרון לתשלום"
    static let statementWords = "תנועות בחשבון|תנועות אחרונות|פירוט תנועות|פירוט עסקאות|דף חשבון"
    static let incomeWords =
        #"[ושה]{0,2}(?:משכורת|(?<!מס )הכנסה|בונוס|זיכוי|הופקדה?|קיבלתי|"#
        + #"החזר(?! (?:ה?הלווא|ה?חוב|ה?משכנת|חודשי)))"#
    static let fillerWords = "שילמתי|קניתי|הוצאתי|עלתה|עלה|בערך|בסך|בשביל|עבור|אצל|של|על|ב"

    static func isPrefix(_ head: Substring) -> Bool {
        let word = String(head.reversed().prefix { $0.isLetter }.reversed())
        return ["ה", "ו", "ב", "ל", "מ", "ש", "כ", "וה", "וב", "ול", "מה", "שה", "כש"].contains(word)
    }

    static func continuesAmount(_ head: Substring) -> Bool {
        String(head.suffix(24)).range(
            of: "[0-9] *(?:אלף|אלפים|אלפי|מיליון|מיליוני|מיליונים|מיליארד|מיליארדים) +ו-?$", options: .regularExpression
        )
            != nil
    }

    static let marks: [(word: String, code: String)] = [
        ("ש\"ח", "ILS"), ("ש״ח", "ILS"), ("NIS", "ILS"),
    ]

    private static let currencies: [(pattern: String, code: String)] = [
        (#"ה?(?:ש["״”']{1,2}ח|שח|שקל(?:ים)?(?: חדש(?:ים)?)?)"#, "ILS"),
        ("NIS", "ILS"),
        ("דולר(?:ים)? קנדי(?:ים)?", "CAD"),
        ("דולר(?:ים)? אוסטרלי(?:ים)?", "AUD"),
        (
            "דולר(?:ים)? (?:ניו[- ]זילנדי|הונג[- ]קונגי|סינגפורי)(?:ים)?|פרנק(?:ים)?(?: שוויצרי(?:ים)?)?|"
                + "ליר(?:ה|ות)(?: טורקי(?:ות|ה))?|ין|רובל(?:ים)?", ""
        ),
        ("ה?דולר(?:ים)?(?: אמריקא(?:יים|י))?", "USD"),
        ("ה?(?:אירו|יורו)", "EUR"),
        (#"ה?(?:פאונד|ליש["״]ט|לירות? שטרלינג)"#, "GBP"),
    ]

    static func currency(at tail: Substring, unknown: String) -> (end: String.Index, code: String)? {
        for (pattern, code) in currencies {
            if let found = NativeArabicText.match("(?:\(pattern))(?!\\p{L})", at: tail) {
                return (found.upperBound, code.isEmpty ? unknown : code)
            }
        }
        return nil
    }

    static func spokenUnit(after text: Substring) -> NativeArabicText.Spoken {
        let space = "[ \\u00A0\\u202F]*"
        let coins = "(?:אגורות|אגורה|סנטים|סנט)"
        if NativeArabicText.match("\(space)\(coins)(?!\\p{L})", at: text) != nil { return .unreadable }
        let fraction =
            "\(space)(?:[\\p{L}₪\"״'”]+\(space)){0,2}(?:ו-?\(space)(?:(?:[0-9]+|\\p{L}+)\(space))?\(coins)|"
            + "ו-?\(space)(?:חצי|רבע)|[0-9]+\(space)\(coins))(?!\\p{L})"
        if NativeArabicText.match(fraction, at: text) != nil { return .unreadable }
        if NativeArabicText.match("\(space)(?:אש|מלש)[\"״]ח(?!\\p{L})", at: text) != nil { return .unreadable }
        let unit = "\(space)(אלף|אלפים|אלפי|מיליון|מיליוני|מיליונים|מיליארד|מיליארדים)(?!\\p{L})"
        guard let found = NativeArabicText.match(unit, at: text) else { return .none }
        let spoken =
            "\(space)(?:ו-?\(space))?(?:חצי|רבע|שליש|מאה|מאתיים|עשרים|שלושים|ארבעים|חמישים|שישים|שבעים|שמונים|"
            + "תשעים|עשרה?|אחד|שניים|(?:שלוש|ארבע|חמש|שש|שבע|שמונה|תשע)(?:ה)?(?: מאות)?|[0-9]+)(?!\\p{L})"
        if NativeArabicText.match(spoken, at: text[found.upperBound...]) != nil { return .unreadable }
        let word = text[found]
        let factor: Decimal = word.contains("מיליארד") ? 1_000_000_000 : word.contains("מיליו") ? 1_000_000 : 1_000
        return .scaled(factor: factor, end: found.upperBound)
    }
}

extension NativeCaptureParser {
    static func addHebrewDates(_ add: DateRule) {
        let months = [
            "ינואר", "פברואר", "מרץ|מרס", "אפריל", "מאי", "יוני", "יולי", "אוגוסט", "ספטמבר", "אוקטובר", "נובמבר",
            "דצמבר",
        ]
        let names = months.joined(separator: "|")
        add(
            #"(?<![\d.])(?:(?<!\p{L})[בהמל]-?)?(\d{1,2})\s+[בל]?-?("# + names + #")(?!\p{L})"#
                + #"(?:,?\s+(?:ב-?)?((?:19|20)\d{2})(?!\d|\s*(?:₪|ש["״]ח|שקל|NIS)))?"#
        ) { parts, today in
            guard let index = months.firstIndex(where: { $0.split(separator: "|").contains { $0 == parts[2] } })
            else { return nil }
            let month = String(index + 1)
            if !parts[3].isEmpty { return day(parts[3], month, parts[1]) }
            if let date = day(String(today.year), month, parts[1]), date <= today { return date }
            return day(String(today.year - 1), month, parts[1])
        }
        let relative = [("היום", 0), ("אתמול|אמש", -1), ("שלשום", -2), ("מחר", 1), ("מחרתיים", 2)]
        for (words, days) in relative {
            add(#"(?<!\p{L})(?:ומ|כש|[ושמ])?(?:"# + words + #")(?!\p{L})"#) { _, today in
                shifted(today, days: days)
            }
        }
    }
}
