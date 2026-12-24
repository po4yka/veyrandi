import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static func dates(in text: String, today: FinancialDate, reading: Reading) -> [DateMatch] {
        dateCandidates(in: text, reading: reading).compactMap { candidate in
            guard let date = candidate.resolve(today) else { return nil }
            return .init(range: candidate.range, date: date)
        }
    }

    struct DateCandidate {
        let range: Range<String.Index>
        let resolve: (FinancialDate) -> FinancialDate?
    }

    typealias DateRule = (String, @escaping ([String], FinancialDate) -> FinancialDate?) -> Void

    static func dateCandidates(in text: String, reading: Reading) -> [DateCandidate] {
        var result: [DateCandidate] = []
        func add(_ pattern: String, _ make: @escaping ([String], FinancialDate) -> FinancialDate?) {
            let whole = NSRange(text.startIndex..., in: text)
            for match in regex(pattern, caseInsensitive: true).matches(in: text, range: whole) {
                guard let range = Range(match.range, in: text),
                    !result.contains(where: { $0.range.overlaps(range) })
                else { continue }
                let groups = (0..<match.numberOfRanges).map { index -> String in
                    Range(match.range(at: index), in: text).map { String(text[$0]) } ?? ""
                }
                result.append(.init(range: range) { make(groups, $0) })
            }
        }
        add(#"(?<!\d)(\d{4})[-/](\d{1,2})[-/](\d{1,2})(?!\d)"#) { parts, _ in
            day(parts[1], parts[2], parts[3])
        }
        addArabicDates(add)
        addHebrewDates(add)
        addEastAsianDates(add, reading: reading)
        addSwedishDates(add, reading: reading)
        addPolishDates(add)
        addFinnishDates(add, reading: reading)
        addDanishDates(add, reading: reading)
        addVietnameseDates(add, reading: reading)
        addNumericDates(add, reading: reading)
        addKoreanDates(add)
        addDashedDates(add, reading: reading)
        addThaiDates(add)
        addHindiDates(add, text: text)
        addNorwegianDates(add, reading: reading)
        addRelativeDays(add, reading: reading)
        let reference = FinancialDate(checkedYear: 2000, month: 12, day: 31)
        return result.filter { candidate in reference.map { candidate.resolve($0) != nil } ?? true }
            .sorted { $0.range.lowerBound < $1.range.lowerBound }
    }

    private static func addNumericDates(_ add: DateRule, reading: Reading) {
        let buddhist = reading.language == "th" || reading.homeCurrency == "THB"
        @Sendable func full(_ year: String) -> String {
            guard year.count == 2 else { return year }
            return buddhist ? NativeThaiText.year(year).map(String.init) ?? year : "20" + year
        }
        add(#"(?<![\d.])(\d{1,2})\.(\d{1,2})\.(\d{4}|\d{2})(?![\d.])"#) { parts, _ in
            day(full(parts[3]), parts[2], parts[1])
        }
        let monthFirst = reading.monthFirst
        add(#"(?<![\d/])(\d{1,2})/(\d{1,2})/(\d{4}|\d{2})(?![\d/])"#) { parts, _ in
            let year = full(parts[3])
            return monthFirst ? day(year, parts[1], parts[2]) : day(year, parts[2], parts[1])
        }
        add(
            #"(?<!\d)(\d{1,2})(?:er|ste|de|e)?\.?\s+(?:de\s+)?(\p{L}{3,10})\.?,?\s+(?:del?\s+)?((?:19|20)\d{2})(?!\d)"#
        ) { parts, _ in
            month(parts[2]).flatMap { day(parts[3], String($0), parts[1]) }
        }
        add(#"(?<!\p{L})(\p{L}{3,10})\.?\s+(\d{1,2}),?\s+((?:19|20)\d{2})(?!\d)"#) { parts, _ in
            month(parts[1]).flatMap { day(parts[3], String($0), parts[2]) }
        }
    }

    private static func addEastAsianDates(_ add: DateRule, reading: Reading) {
        add(#"令和\s*(\d{1,2})年\s*(\d{1,2})月\s*(\d{1,2})日"#) { parts, _ in
            Int(parts[1]).flatMap { day(String($0 + 2018), parts[2], parts[3]) }
        }
        add(#"(?:民國\s?)?(?<!\d)(\d{3,4})\s?年\s?(\d{1,2})\s?月\s?(\d{1,2})\s?[日號]"#) { parts, _ in
            NativeEastAsianText.year(parts[1]).flatMap { day(String($0), parts[2], parts[3]) }
        }
        add(#"(?<!\d)((?:19|20)\d{2})年\s*(\d{1,2})月\s*(\d{1,2})[日号]?(?!\d)"#) { parts, _ in
            day(parts[1], parts[2], parts[3])
        }
        add(#"(?<![\d./])(1\d{2})([/.])(\d{2})\2(\d{2})(?![\d./])"#) { parts, _ in
            NativeEastAsianText.year(parts[1]).flatMap { day(String($0), parts[3], parts[4]) }
        }
        addExplicitYearDates(add)
        let rollsBack = reading.homeCurrency.map { ["TWD", "HKD", "MOP"].contains($0) } ?? false
        add(#"(?<!\d)(?<!\d年)(\d{1,2})\s?月\s?(\d{1,2})\s?([日号號])"#) { parts, today in
            let date = day(String(today.year), parts[1], parts[2])
            guard rollsBack || parts[3] == "號", date.map({ $0 > today }) ?? true else { return date }
            return day(String(today.year - 1), parts[1], parts[2])
        }
        if reading.homeCurrency == "KRW" {
            add(#"(?<![\d.])(2\d)\.(0[1-9]|1[0-2])\.(0[1-9]|[12]\d|3[01])(?![\d.])"#) { parts, _ in
                day("20" + parts[1], parts[2], parts[3])
            }
        }
    }

    private static func addExplicitYearDates(_ add: DateRule) {
        add(#"(?<![\d.])(?<!平成|昭和)(2\d)年\s*(\d{1,2})\s?月\s?(\d{1,2})\s?[日号號]"#) { parts, _ in
            day("20" + parts[1], parts[2], parts[3])
        }
        add(#"(今年|去年|昨年|前年|明年|来年|來年)の?\s?(\d{1,2})\s?月\s?(\d{1,2})\s?[日号號]"#) { parts, today in
            let offsets = ["今年": 0, "去年": -1, "昨年": -1, "前年": -2, "明年": 1, "来年": 1, "來年": 1]
            return offsets[parts[1]].flatMap { day(String(today.year + $0), parts[2], parts[3]) }
        }
    }

    private static func addRelativeDays(_ add: DateRule, reading: Reading) {
        let hier = [nil, "fr"].contains(reading.language) ? "|hier" : ""
        let words: [(spaced: String, unspaced: String?, days: Int)] = [
            (
                "today|vandaag|vanmorgen|vanochtend|vanmiddag|vanavond|"
                    + "сегодня|сьогодні|heute|aujourd['’]hui|oggi|hoje|hoy|bugün|"
                    + "hari ini|tadi(?! malam)(?: pagi| siang| sore)?", "今天|今日(?!头条)|本日", 0
            ),
            (
                "day before yesterday|eergisteren|позавчера|позавчора|vorgestern|avant-hier|l['’]altro ieri|"
                    + "ieri l['’]altro|"
                    + "avant['’]?ieri|anteontem|antes de ontem|anteayer|antier|evvels[iİı] gün|öncek[iİı] gün|"
                    + "kemarin dulu|kemarin lusa",
                "(?<!大)前天|一昨日|おととい", -2
            ),
            (
                "yesterday|gisteren|gisterochtend|gistermiddag|gisteravond|gisterenavond|gisterenochtend|gistermorgen|"
                    + "вчера|вчора|учора|gestern|ieri|ontem|ayer|dün|"
                    + "kemarin(?: pagi| siang| sore| malam)?|tadi malam|semalam" + hier,
                "昨天|昨日|昨晚|きのう", -1
            ),
            ("overmorgen|depois de amanhã|pasado mañana|lusa", "后天", 2),
            (
                "tomorrow|завтра|(?<!am )(?<!jeden )(?<!guten )(?<!deze )(?<!elke )(?<!goede )morgen|"
                    + "morgenochtend|morgenmiddag|morgenavond|demain|domani|amanhã|"
                    + "(?<!(?:la|esta|una|cada) )mañana|yar[iİı]n|besok",
                "明天|明日(?!葉)", 1
            ),
        ]
        add("大前天") { _, today in shifted(today, days: -3) }
        for (spaced, unspaced, days) in words {
            let pattern = #"(?<!\p{L})(?:"# + spaced + #")(?!\p{L})"# + (unspaced.map { "|" + $0 } ?? "")
            add(pattern) { _, today in shifted(today, days: days) }
        }
    }

    private static func addKoreanDates(_ add: DateRule) {
        let particle = #"(?:(?:에는|에|은|는|의|부터|까지|도)(?!\p{L}))?"#
        add(#"(?<!\d)(\d{4})\s?년\s?(\d{1,2})\s?월\s?(\d{1,2})\s?일"# + particle) { parts, _ in
            day(parts[1], parts[2], parts[3])
        }
        add(
            #"(?<![\d.])((?:19|20)\d{2})\.[ \u00A0]?(\d{1,2})\.[ \u00A0]?(\d{1,2})(?!\.?\d)\.?"# + particle
        ) { parts, _ in
            day(parts[1], parts[2], parts[3])
        }
        add(
            #"(?<!\d)(?:(?:(\d{2})\s?년|(작년|지난해|올해|내년))\s?)?(\d{1,2})\s?월\s?(\d{1,2})\s?일"# + particle
        ) { parts, today in
            let offsets = ["작년": -1, "지난해": -1, "올해": 0, "내년": 1]
            if let year = Int(parts[1]) { return day(String(2000 + year), parts[3], parts[4]) }
            if let offset = offsets[parts[2]] { return day(String(today.year + offset), parts[3], parts[4]) }
            if let date = day(String(today.year), parts[3], parts[4]), date <= today { return date }
            return day(String(today.year - 1), parts[3], parts[4])
        }
        let relative = [
            ("오늘(?:아침|점심|저녁)?", 0), ("어제(?:아침|저녁|밤)?|어젯밤", -1), ("그저께|엊그제|그제", -2), ("내일", 1),
        ]
        for (words, days) in relative {
            add(#"(?<!\p{L})(?:"# + words + #")(?:은|는|도|의|에|부터|까지)?(?!\p{L})"#) { _, today in
                shifted(today, days: days)
            }
        }
    }

    private static func addDashedDates(_ add: DateRule, reading: Reading) {
        let monthFirst = reading.monthFirst
        add(#"(?<![\d-])(\d{1,2})-(\d{1,2})-(\d{4}|\d{2})(?![\d-])"#) { parts, _ in
            let year = parts[3].count == 2 ? "20" + parts[3] : parts[3]
            return monthFirst ? day(year, parts[1], parts[2]) : day(year, parts[2], parts[1])
        }
    }

    private static func addThaiDates(_ add: DateRule) {
        let notMoney = #"(?![\d.,]|\s*(?:บาท|฿|บ\.))"#
        add(
            #"(?<![\d.])(\d{1,2})\s*("# + NativeThaiText.monthNames + #")(?:\s*(?:พ\.ศ\.|ค\.ศ\.)?\s*"#
                + #"((?:19|20)\d{2}|25[4-9]\d|[67]\d)"# + notMoney + ")?"
        ) { parts, today in
            guard let month = NativeThaiText.month(parts[2]).map(String.init) else { return nil }
            if let year = NativeThaiText.year(parts[3]) { return day(String(year), month, parts[1]) }
            if let date = day(String(today.year), month, parts[1]), date <= today { return date }
            return day(String(today.year - 1), month, parts[1])
        }
        for (words, days) in NativeThaiText.relativeDays {
            add(words) { _, today in shifted(today, days: days) }
        }
    }
}

extension NativeCaptureParser {
    static func shifted(_ day: FinancialDate, days: Int) -> FinancialDate? {
        do {
            return try day.adding(days: days)
        } catch {
            return nil
        }
    }

    static func day(_ year: String, _ month: String, _ day: String) -> FinancialDate? {
        guard let year = Int(NativeEastAsianText.halfwidth(year)),
            let month = Int(NativeEastAsianText.halfwidth(month)),
            let day = Int(NativeEastAsianText.halfwidth(day))
        else { return nil }
        return FinancialDate(checkedYear: NativeThaiText.commonEra(year), month: month, day: day)
    }

    private static let monthNames: [[String]] = [
        [
            "january", "february", "march", "april", "may", "june", "july", "august", "september", "october",
            "november", "december",
        ],
        [
            "januar", "februar", "märz", "april", "mai", "juni", "juli", "august", "september", "oktober", "november",
            "dezember",
        ],
        [
            "enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre",
            "noviembre", "diciembre",
        ],
        [
            "gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio", "agosto", "settembre", "ottobre",
            "novembre", "dicembre",
        ],
        [
            "janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro",
            "novembro", "dezembro",
        ],
        [
            "ocak", "şubat", "mart", "nisan", "mayis", "haziran", "temmuz", "ağustos", "eylül", "ekim", "kasim",
            "aralik",
        ],
        [
            "januari", "februari", "maart", "april", "mei", "juni", "juli", "augustus", "september", "oktober",
            "november", "december",
        ],
        [
            "januari", "februari", "maret", "april", "mei", "juni", "juli", "agustus", "september", "oktober",
            "november", "desember",
        ],
    ]

    private static func month(_ word: String) -> Int? {
        let french = [
            "janvier", "fevrier", "mars", "avril", "mai", "juin", "juillet", "aout", "septembre", "octobre",
            "novembre", "decembre",
        ]
        let russian = [
            ("январ", 1), ("феврал", 2), ("март", 3), ("апрел", 4), ("июн", 6), ("июл", 7), ("август", 8),
            ("сентябр", 9), ("октябр", 10), ("ноябр", 11), ("декабр", 12),
        ]
        let lowered = word.caseKey
        guard lowered.count >= 3 else { return nil }
        if ["май", "мая", "мае"].contains(lowered) { return 5 }
        if ["jän", "jänner", "mrz", "mrt"].contains(lowered) { return lowered.hasPrefix("m") ? 3 : 1 }
        if ["agt", "ags"].contains(lowered) { return 8 }
        for names in monthNames + ukrainianMonthNames + [danishMonthNames] {
            if let index = names.firstIndex(where: { $0.hasPrefix(lowered) }) { return index + 1 }
        }
        let folded = lowered.folding(options: .diacriticInsensitive, locale: Locale(identifier: "fr_FR"))
        if let index = french.firstIndex(where: { $0.hasPrefix(folded) }) { return index + 1 }
        if "setiembre".hasPrefix(lowered) { return 9 }
        return russian.first { stem, _ in
            stem.hasPrefix(lowered) || (lowered.hasPrefix(stem) && lowered.count <= stem.count + 2)
        }?.1
    }
}
