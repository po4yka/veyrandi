import Foundation

enum NativeArabicText {
    static func westernDigits(_ text: String) -> String {
        var result = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0x0660...0x0669: result.append(Unicode.Scalar(scalar.value - 0x0630) ?? scalar)
            case 0x06F0...0x06F9: result.append(Unicode.Scalar(scalar.value - 0x06C0) ?? scalar)
            case 0x061C, 0x200E, 0x200F, 0x202A...0x202E, 0x2066...0x2069: continue
            default: result.append(scalar)
            }
        }
        return String(result)
    }

    static func unmarked(_ text: some StringProtocol) -> String {
        let scalars = text.unicodeScalars.filter { !(0x064B...0x0652).contains($0.value) && $0 != "ـ" }
        return String(String.UnicodeScalarView(scalars))
    }

    static func isPrefix(_ head: Substring) -> Bool {
        let word = unmarked(String(head.reversed().prefix { $0.isLetter }.reversed()))
        return ["ال", "و", "وال", "ب", "بال", "ل", "لل", "ف", "فال"].contains(word)
    }

    private static let families: [String: (codes: [String], usual: String?)] = [
        "ريال": (["SAR", "QAR", "OMR", "YER"], nil), "درهم": (["AED", "MAD"], nil),
        "دينار": (["KWD", "JOD", "BHD", "IQD", "LYD", "DZD", "TND"], nil), "جنيه": (["EGP", "SDG", "SSP"], nil),
        "ليرة": (["LBP", "SYP", "TRY"], nil), "دولار": (["USD"], "USD"), "يورو": (["EUR"], "EUR"),
        "روبية": (["INR", "PKR", "NPR", "LKR"], nil), "ين": (["JPY"], "JPY"), "يوان": (["CNY"], "CNY"),
        "روبل": (["RUB"], "RUB"),
    ]

    private static let plurals = [
        "ريالات": "ريال", "دراهم": "درهم", "دنانير": "دينار", "جنيهات": "جنيه", "ليرات": "ليرة", "ليره": "ليرة",
        "دولارات": "دولار", "روبيات": "روبية",
    ]

    private static let nationalities: [(stem: String, families: [String], code: String)] = [
        ("سعود", ["ريال"], "SAR"), ("قطر", ["ريال"], "QAR"), ("عمان", ["ريال"], "OMR"), ("يمن", ["ريال"], "YER"),
        ("امارات", ["درهم"], "AED"), ("مغرب", ["درهم"], "MAD"), ("كويت", ["دينار"], "KWD"),
        ("اردن", ["دينار"], "JOD"), ("بحرين", ["دينار"], "BHD"), ("عراق", ["دينار"], "IQD"),
        ("ليب", ["دينار"], "LYD"), ("جزائر", ["دينار"], "DZD"), ("تونس", ["دينار"], "TND"),
        ("مصر", ["جنيه"], "EGP"), ("سودان", ["جنيه"], "SDG"), ("استرلين", ["جنيه"], "GBP"),
        ("لبنان", ["ليرة"], "LBP"), ("سور", ["ليرة"], "SYP"), ("ترك", ["ليرة"], "TRY"),
        ("امريك", ["دولار"], "USD"), ("اميرك", ["دولار"], "USD"), ("كند", ["دولار"], "CAD"),
        ("استرال", ["دولار"], "AUD"), ("هند", ["روبية"], "INR"), ("باكستان", ["روبية"], "PKR"),
    ]

    private static func nationality(_ word: String, of family: String) -> String? {
        var folded = word.replacing(#/[أإآ]/#, with: "ا")
        if folded.hasPrefix("ال") { folded.removeFirst(2) }
        let endings = ["", "ي", "يا", "ية", "يه", "يان", "يين", "ين"]
        return nationalities.first { item in
            item.families.contains(family) && folded.hasPrefix(item.stem)
                && endings.contains(String(folded.dropFirst(item.stem.count)))
        }?.code
    }

    static let marks: [(word: String, code: String)] = [
        ("ر.س", "SAR"), ("د.إ", "AED"), ("ج.م", "EGP"), ("د.ك", "KWD"), ("ر.ق", "QAR"), ("ر.ع", "OMR"),
        ("د.أ", "JOD"), ("د.ب", "BHD"), ("د.م", "MAD"), ("ل.ل", "LBP"), ("د.ع", "IQD"), ("د.ت", "TND"),
    ].flatMap { [($0.0, $0.1), ($0.0 + ".", $0.1)] }

    static func number(_ token: String) -> String? {
        guard token.contains(where: { $0 == "٫" || $0 == "٬" }) else { return nil }
        let parts = token.split(separator: "٫", omittingEmptySubsequences: false)
        let groups = parts[0].split(separator: "٬", omittingEmptySubsequences: false)
        guard parts.count <= 2, parts.count == 2 ? parts[1].allSatisfy(\.isNumber) : true,
            groups.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isNumber) }),
            groups.count == 1 || groups[0].count <= 3 && groups.dropFirst().allSatisfy({ $0.count == 3 })
        else { return nil }
        let integer = groups.joined()
        return parts.count == 2 ? integer + "." + parts[1] : integer
    }

    static func currency(
        at tail: Substring, home: String?, unknown: String
    ) -> (end: String.Index, code: String)? {
        if let mark = marks.reversed().first(where: { tail.hasPrefix($0.word) }) {
            return (tail.index(tail.startIndex, offsetBy: mark.word.count), mark.code)
        }
        var rest = tail
        func word() -> (end: String.Index, value: String)? {
            let found = rest.prefix { $0.isLetter }
            guard !found.isEmpty else { return nil }
            rest = rest[found.endIndex...].drop { $0 == " " }
            return (found.endIndex, unmarked(found))
        }
        guard let first = word() else { return nil }
        var name = plurals[first.value] ?? first.value
        if families[name] == nil, name.hasSuffix("ا") { name.removeLast() }
        guard let family = families[name] else { return nil }
        if let second = word(), let code = nationality(second.value, of: name) { return (second.end, code) }
        let local = home.flatMap { family.codes.contains($0) ? $0 : nil }
        return (first.end, family.usual ?? local ?? unknown)
    }

    enum Spoken {
        case none
        case scaled(factor: Decimal, end: String.Index)
        case unreadable
    }

    static func match(_ pattern: String, at text: Substring) -> Range<String.Index>? {
        let range = NSRange(text.startIndex..<text.endIndex, in: text.base)
        let found = expression("^(?:\(pattern))").firstMatch(in: text.base, range: range)
        return found.flatMap { Range($0.range, in: text.base) }
    }

    private static func expression(_ pattern: String) -> NSRegularExpression {
        do {
            return try NSRegularExpression(pattern: pattern)
        } catch {
            preconditionFailure("arabic pattern: \(error)")
        }
    }

    static func spokenUnit(after text: Substring) -> Spoken {
        let space = "[ \\u00A0\\u202F]*"
        let coins = "(?:هللة|هللات|هلله|فلس|فلوس|قرش|قروش)"
        if match("\(space)\(coins)(?!\\p{L})", at: text) != nil {
            return .unreadable
        }
        let fraction = "\(space)(?:\\p{L}+\(space)){0,2}و\(space)(?:(?:[0-9]+\(space))?\(coins)|نصف|ربع)(?!\\p{L})"
        if match(fraction, at: text) != nil { return .unreadable }
        let unit = "\(space)(ألف|الف|آلاف|الاف|مليون|ملايين|مليار|مليارات)(?:\\u064B?ا\\u064B?|\\u064B)?(?!\\p{L})"
        guard let found = match(unit, at: text) else { return .none }
        let number =
            "\(space)و\(space)(?:نصف|ربع|ثلث|\\p{L}*(?:مئة|مائة|مية)|\\p{L}+(?:ون|ين)(?!\\p{L})|"
            + "(?:واحد|اثن|ثلاث|أربع|خمس|ست|سبع|ثمان|تسع|عشر)\\p{L}*)"
        if match(number, at: text[found.upperBound...]) != nil { return .unreadable }
        let word = text[found]
        let factor: Decimal = word.contains("مليار") ? 1_000_000_000 : word.contains("مل") ? 1_000_000 : 1_000
        return .scaled(factor: factor, end: found.upperBound)
    }
}
