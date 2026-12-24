import Foundation
import VeyrandiCore

extension NativeConversationAmountCheck {
    static let months: Set<String> = [
        "january", "february", "march", "april", "june", "july", "august", "september", "october", "november",
        "december", "января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября",
        "ноября", "декабря", "janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre",
        "octobre", "novembre", "décembre", "gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio",
        "agosto", "settembre", "ottobre", "dicembre", "janeiro", "fevereiro", "março", "abril", "maio", "junho",
        "julho", "setembro", "outubro", "novembro", "dezembro", "enero", "febrero", "mayo", "junio", "julio",
        "septiembre", "setiembre", "octubre", "noviembre", "diciembre", "ocak", "şubat", "mart", "nisan", "mayis",
        "haziran", "temmuz", "ağustos", "eylül", "ekim", "kasim", "aralik", "يناير", "فبراير", "مارس", "أبريل",
        "إبريل", "مايو", "يونيو", "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر", "كانون", "شباط",
        "آذار", "نيسان", "أيار", "حزيران", "تموز", "أيلول", "تشرين", "januari", "februari", "maart", "mei",
        "augustus", "augusti", "marts", "maj",
    ]
    static let polishMonths: Set<String> = [
        "stycznia", "lutego", "marca", "kwietnia", "maja", "czerwca", "lipca", "sierpnia", "września",
        "października", "listopada", "grudnia",
    ]
    static let germanMonths: Set<String> = [
        "januar", "februar", "märz", "mai", "juni", "juli", "oktober", "dezember",
    ]
    static let numberEndings: Set<String> = ["х", "м", "мя", "ми", "ти", "го", "е", "й", "я"]

    func withoutDates(_ text: Substring) -> String {
        let plain = String(text.replacing(#/\b[0-9]{4}-[0-9]{2}-[0-9]{2}(?![0-9])/#, with: " "))
        return Self.joiningSpanishDates(plain)
            .replacingOccurrences(of: Self.monthAndDay, with: " ", options: .regularExpression)
            .replacingOccurrences(of: Self.thaiDates(years), with: " ", options: .regularExpression)
            .replacing(#/一番|一部|一方|一時|十分(?![钱錢之])/#, with: " ")
    }

    func isYear(_ unit: String, kind: Counted?, before: Substring, after: Substring) -> Bool {
        if Self.yearWords.contains(unit) || unit == "an" && language == .french { return true }
        if unit.hasPrefix("년") || unit.hasPrefix("年") || unit == "में" && language == .hindi { return true }
        guard kind == nil || unit == "an" else { return false }
        let lead = String(
            before.reversed().drop(while: { $0 == " " || $0 == "," || $0.isNumber }).prefix(while: \.isLetter)
                .reversed()
        ).caseKey
        let named = lead == "de" ? Self.word(beforeLast: before) : lead
        if Self.hebrewYearLeads.contains(named) || Self.followsHebrewYearPrefix(before) { return true }
        if let leads = Self.nordicYearLeads[language], leads.contains(named) { return true }
        let words = [
            Self.yearLeads, Self.months, Self.norwegianMonths, Self.polishMonths, Self.hindiYearWords,
            Self.hindiMonths, Self.finnishYearLeads, Self.hebrewMonths,
        ]
        return Self.isTurkishYearSuffix(after) || words.contains { $0.contains(named) }
    }

    func isDate(_ count: Int, unit: String, before: Substring, tail: Substring) -> Bool {
        let previous = String(
            before.reversed().drop(while: { $0 == " " || $0 == "\u{00A0}" }).prefix(while: \.isLetter).reversed()
        ).caseKey
        let month = unit == "de" ? Self.word(after: tail.dropFirst(unit.count)) : unit
        let months = [
            Self.months, Self.germanMonths, Self.norwegianMonths, Self.polishMonths, Self.hindiMonths,
            Self.finnishMonths, Self.hebrewMonths,
        ]
        let named = months.contains { $0.contains(month) }
        let day =
            named || previous != "mai" && Self.months.contains(previous) || Self.hindiMonths.contains(previous)
            || Self.isEastAsianDay(unit, previous: previous)
        if (1...31).contains(count), day { return true }
        return (1...12).contains(count) && (Self.isKoreanWord("월", unit) || unit.hasPrefix("月"))
    }

    static func startsHangul(_ text: Substring) -> Bool {
        text.unicodeScalars.first.map { (0xAC00...0xD7A3).contains($0.value) } ?? false
    }

    static func isKoreanWord(_ word: String, _ unit: String) -> Bool {
        guard unit.hasPrefix(word) else { return false }
        let ending = String(unit.dropFirst(word.count))
        let particle = "^(?:\(NativeCaptureParser.koreanParticles))$"
        return ending.isEmpty || NativeCaptureParser.matches(particle, in: ending)
    }
}

extension NativeConversationAmountCheck {
    private static let yearWords: Set<String> = [
        "год", "года", "году", "годом", "годе", "year", "jahr", "jahre", "jahres", "anno", "année", "ano", "año",
        "yil", "yili", "yilda", "yilinda", "rok", "roku", "rokiem",
    ]
    private static let yearLeads: Set<String> = [
        "in", "during", "since", "until", "by", "from", "year", "в", "с", "за", "до", "январь", "январе", "февраль",
        "феврале", "март", "марте", "апрель", "апреле", "май", "мае", "июнь", "июне", "июль", "июле", "август",
        "августе", "сентябрь", "сентябре", "октябрь", "октябре", "ноябрь", "ноябре", "декабрь", "декабре",
        "im", "seit", "jahr", "januar", "februar", "märz", "juni", "juli", "oktober", "dezember",
        "sinds", "vanaf", "en", "depuis", "nel", "dal", "em", "desde", "até", "ano", "hasta", "durante", "año",
        "yil", "في", "منذ",
        "حتى", "عام", "سنة", "w", "od",
        "styczniu", "lutym", "marcu", "kwietniu", "maju", "czerwcu", "lipcu", "sierpniu", "wrześniu", "październiku",
        "listopadzie", "grudniu", "roku", "styczeń", "luty", "marzec", "kwiecień", "maj", "czerwiec", "lipiec",
        "sierpień", "wrzesień", "październik", "listopad", "grudzień",
    ]
    private static let nordicYearLeads: [AppLanguage: Set<String>] = [
        .swedish: ["från", "sedan", "till", "under", "år"], .norwegian: ["i", "siden", "fra", "til"],
        .danish: ["i", "siden", "fra", "til", "året"],
    ]
    private static let turkishYearSuffixes: Set<String> = ["da", "de", "ta", "te", "dan", "den", "tan", "ten"]

    private static func isEastAsianDay(_ unit: String, previous: String) -> Bool {
        if isKoreanWord("일", unit) { return previous.hasSuffix("월") }
        if unit.hasPrefix("號") || unit.hasPrefix("号") { return true }
        return unit.hasPrefix("日") && !unit.hasPrefix("日間") && !unit.hasPrefix("日本")
    }

    private static func isTurkishYearSuffix(_ text: Substring) -> Bool {
        guard text.first == "’" || text.first == "'" else { return false }
        return turkishYearSuffixes.contains(text.dropFirst().prefix(while: \.isLetter).caseKey)
    }

    private static func word(beforeLast text: Substring) -> String {
        text.split(whereSeparator: { !$0.isLetter }).dropLast().last?.caseKey ?? ""
    }

    private static func word(after text: Substring) -> String {
        text.drop(while: { $0 == " " || $0 == "\u{00A0}" }).prefix(while: \.isLetter).caseKey
    }

    private static let monthAndDay = "(?<![0-9])(?:1[0-2]|[1-9])月(?:(?:3[01]|[12][0-9]|[1-9])[日号號])?"

    private static let spanishMonths =
        "(?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|setiembre|octubre|noviembre|diciembre)"

    private static func joiningSpanishDates(_ text: String) -> String {
        [
            #"(?<!\p{L})("# + spanishMonths + #")\s+del?\s+(?=[0-9]{4})"#,
            #"(?<![0-9])([0-9]{1,2})\s+de\s+(?="# + spanishMonths + #"(?!\p{L}))"#,
        ].reduce(text) { value, pattern in
            NativeCaptureParser.regex(pattern, caseInsensitive: true).stringByReplacingMatches(
                in: value, range: NSRange(value.startIndex..., in: value), withTemplate: "$1 ")
        }
    }
}
