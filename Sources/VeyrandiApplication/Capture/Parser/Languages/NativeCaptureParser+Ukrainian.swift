import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static let ukrainianMonthNames = [
        [
            "січня", "лютого", "березня", "квітня", "травня", "червня", "липня", "серпня", "вересня", "жовтня",
            "листопада", "грудня",
        ],
        [
            "січень", "лютий", "березень", "квітень", "травень", "червень", "липень", "серпень", "вересень",
            "жовтень", "листопад", "грудень",
        ],
    ]

    static let ukrainianCurrencyWords: [String: Set<String>] = [
        "UAH": ["uah", "грн", "гривня", "гривні", "гривень", "гривню", "гривнею", "гривнях", "гривнями"],
        "USD": ["долар", "долара", "долари", "доларів"],
        "EUR": ["євро"],
        "GBP": ["фунт", "фунта", "фунти", "фунтів"],
        "PLN": ["злотий", "злоті", "злотих"],
    ]

    static let ukrainianJoiners = ["uk": "|і|й|та"]
    static let ukrainianShortWords = ["uk": #"|р(?=\.)|у|в"#]
    static let ukrainianTotals = "разом|усього|до сплати|сума"
    static let ukrainianInvoice = "рахунок-фактура|рахунок на оплату|оплатити до|сплатити до|до сплати|термін оплати"
    static let ukrainianBalance = "залишок"
    static let ukrainianSummary = "витрачено|витрати|доходи|надходження"
    static let ukrainianWeekdays =
        "понеділок|вівторок|середа|четвер|п['’ʼ]ятниця|субота|неділя|нд"
    static let ukrainianStatement =
        #"виписк\p{L}*|операції|рух (?:коштів|по)|(?:вхідний|вихідний) залишок"#
    static let ukrainianHeadingWords =
        "разом|усього|до|сплати|залишок|початок|кінець|початковий|кінцевий|виписка|виписки|період|з|по|від"
    static let ukrainianIncome =
        #"надходжен\p{L}*|дох[іо]д\p{L}*|отримав\p{L}*|отримал\p{L}*|отримано|повернення|премі[яюї]\p{L}*"#
    static let ukrainianFiller =
        #"витратив\p{L}*|витратил\p{L}|заплатив\p{L}*|заплатил\p{L}|купив\p{L}*|купил\p{L}|сплатив\p{L}*|"#
        + #"сплатил\p{L}|коштувал\p{L}|коштує|приблизно|близько"#
    static let ukrainianUnclearRepeat = "іноді|час від часу|нерегулярно"
    static let ukrainianMonthly = "щомісяця|щомісячно|кожен місяць|кожного місяця|раз на місяць|на місяць"
    static let ukrainianWeekly = "щотижня|щотижнево|кожен тиждень|кожного тижня|раз на тиждень"
    static let ukrainianYearly = "щороку|щорічно|кожен рік|кожного року|раз на рік"

    static func multiplied(
        _ amount: (value: ExactDecimal, end: String.Index), in text: String
    ) -> (value: ExactDecimal, end: String.Index) {
        let pattern =
            #"^[ \u00A0\u202F]?(?:(тис(?:яч[аіу]?|\.)?)|(млн\.?|мільйон(?:а|и|ів)?)|(млрд\.?|мільярд(?:а|и|ів)?))"#
            + #"(?!\p{L})"#
        let tail = String(text[amount.end...].prefix(16))
        guard
            let match = regex(pattern, caseInsensitive: true).firstMatch(
                in: tail, range: NSRange(tail.startIndex..., in: tail)),
            let found = Range(match.range, in: tail),
            let factor = zip(1..., [1_000, 1_000_000, 1_000_000_000] as [Decimal])
                .first(where: { match.range(at: $0.0).location != NSNotFound })?.1,
            let value = ExactDecimal(exactly: "\(amount.value.decimalValue * factor)")
        else { return amount }
        return (value, text.index(amount.end, offsetBy: tail[found].count))
    }

    static func withKopiykas(
        _ value: ExactDecimal, code: String?, end: String.Index, in text: String, language: String?
    ) -> (value: ExactDecimal, code: String?, end: String.Index) {
        let tail = String(text[end...].prefix(20))
        func match(_ pattern: String) -> (matched: String, digits: String)? {
            guard
                let found = regex(pattern, caseInsensitive: true).firstMatch(
                    in: tail, range: NSRange(tail.startIndex..., in: tail)),
                let whole = Range(found.range, in: tail)
            else { return nil }
            let digits =
                found.numberOfRanges > 1 ? Range(found.range(at: 1), in: tail).map { String(tail[$0]) } ?? "" : ""
            return (String(tail[whole]), digits)
        }
        let space = #"[ \u00A0\u202F]"#
        let kopiyka = #"(?:копійк[аиу]|копійок|коп\.?)(?!\p{L})"#
        if code == "UAH", let cents = match("^\(space)*([0-9]{1,2})\(space)?\(kopiyka)"),
            let part = Decimal(string: cents.digits),
            let total = ExactDecimal(exactly: "\(value.decimalValue + part / 100)")
        {
            return (total, code, text.index(end, offsetBy: cents.matched.count))
        }
        let alone = language == "uk" ? kopiyka : #"(?:копійк[аиу]|копійок)(?!\p{L})"#
        if code == nil, let unit = match("^\(space)?\(alone)"),
            let part = ExactDecimal(exactly: "\(value.decimalValue / 100)")
        {
            return (part, "UAH", text.index(end, offsetBy: unit.matched.count))
        }
        return (value, code, end)
    }
}
