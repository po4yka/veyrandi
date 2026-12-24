import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    private static let arabicMonths: [(names: String, month: Int)] = [
        ("يناير|كانون الثاني|جانفي", 1), ("فبراير|شباط|فيفري", 2), ("مارس|آذار", 3),
        ("أبريل|إبريل|ابريل|نيسان|أفريل", 4),
        ("مايو|أيار|ماي", 5), ("يونيو|يونيه|حزيران|جوان", 6), ("يوليو|يوليه|تموز|جويلية|يوليوز", 7),
        ("أغسطس|اغسطس|آب|أوت|غشت", 8), ("سبتمبر|أيلول|شتنبر", 9), ("أكتوبر|اكتوبر|تشرين الأول", 10),
        ("نوفمبر|تشرين الثاني|نونبر", 11), ("ديسمبر|كانون الأول|دجنبر", 12),
    ]

    static func addArabicDates(_ add: DateRule) {
        for (names, month) in arabicMonths {
            let pattern = [
                #"(?<!\d)(\d{1,2})\s+(?:من\s+)?(?:شهر\s+)?(?:"#, names,
                #")(?!\p{L})(?:\s*،?\s+((?:19|20)\d{2})(?!\d))?"#,
            ].joined()
            add(pattern) { parts, today in
                if !parts[2].isEmpty { return day(parts[2], String(month), parts[1]) }
                if let date = day(String(today.year), String(month), parts[1]), date <= today { return date }
                return day(String(today.year - 1), String(month), parts[1])
            }
        }
        let relative = [
            ("[أا]ول (?:من )?[أا]مس|[أا]مس ال[أا]ول|قبل [أا]مس", -2), ("بعد غد|بعد الغد", 2),
            ("(?:ال)?[أا]مس|البارحة", -1), ("اليوم", 0), ("غد(?:ًا|اً)", 1),
        ]
        for (words, days) in relative {
            add(#"(?<!\p{L})[وف]?(?:ب)?(?:"# + words + #")(?!\p{L})"#) { _, today in shifted(today, days: days) }
        }
    }
}
