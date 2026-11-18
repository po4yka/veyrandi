import Foundation
import VeyrandiCore

/// Splits a sentence into text and amounts, and refuses any amount that the app did not calculate.
struct NativeConversationAmountCheck {
    private let values: [String: NativeConversationValue]
    private let records: [String: NativeConversationRecord]
    private let currencies: Set<String>
    private let limits: [Counted: Int]
    private let years: ClosedRange<Int>

    /// Whole words: an abbreviation or a currency name that also occurs inside ordinary words.
    private static let exactWords: Set<String> = [
        "dollar", "dollars", "euro", "euros", "pound", "pounds", "lari", "ruble", "rubles", "rouble", "roubles",
        "cent", "cents", "buck", "bucks", "yen", "yuan", "bn", "mn", "евро", "лари", "иен", "йен", "юань", "юаней",
        "млн", "млрд", "трлн", "тыс", "руб", "долл", "коп",
    ]
    /// Parts of a word, so "полмиллиона" and "half-million" are refused too.
    private static let wordParts = [
        "hundred", "thousand", "million", "billion", "trillion", "тысяч", "миллион", "миллиард", "триллион", "рубл",
        "доллар",
    ]
    private static let wordStarts = ["сотн", "фунт", "копе", "центов", "десятк", "дюжин"]
    /// A count or a period is written in digits, so a number word can only stand for an amount. "one" and "один"
    /// stay out: they are also ordinary pronouns. "семью" stays out: it is also a form of "семья".
    private static let numberWords: Set<String> = [
        "zero", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
        "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty", "thirty",
        "forty", "fifty", "sixty", "seventy", "eighty", "ninety", "dozen", "dozens",
        "ноль", "нуль", "ноля", "нуля", "два", "две", "двух", "двум", "двумя", "три", "трёх", "трех", "трём", "трем",
        "тремя", "четыре", "четырёх", "четырех", "четырём", "четырем", "четырьмя", "пять", "пяти", "пятью",
        "шесть", "шести", "шестью", "семь", "семи", "восемь", "восьми", "восемью", "восьмью", "девять", "девяти",
        "девятью", "десять", "десяти", "десятью", "сорок", "сорока", "девяносто", "девяноста", "сто", "ста",
        "полтора", "полторы", "полутора",
    ]
    /// The Russian numbers from 11 to 900 start with one of these parts, in each case form.
    private static let numberStarts = [
        "одиннадцат", "двенадцат", "тринадцат", "четырнадцат", "пятнадцат", "шестнадцат", "семнадцат",
        "восемнадцат", "девятнадцат", "двадцат", "тридцат", "пятьдесят", "пятидесят", "шестьдесят", "шестидесят",
        "семьдесят", "семидесят", "восемьдесят", "восьмидесят", "двести", "двухсот", "двумстам", "триста", "трёхсот",
        "трехсот", "четыреста", "четырёхсот", "четырехсот", "пятьсот", "пятисот", "шестьсот", "шестисот", "семьсот",
        "семисот", "восемьсот", "восьмисот", "девятьсот", "девятисот",
    ]
    /// What a number in digits can count. The context of the request bounds each kind, so an amount cannot pass as
    /// a count: the input holds no more records, categories or days than these.
    private enum Counted { case day, week, month, year, hour, record, category, account, subscription, budget, plan }
    /// The English units, singular to plural. The form must agree with the number, so "a 900 payment" is refused
    /// while "3 payments" passes.
    private static let units: [String: (plural: String, kind: Counted)] = [
        "day": ("days", .day), "week": ("weeks", .week), "month": ("months", .month), "year": ("years", .year),
        "hour": ("hours", .hour), "record": ("records", .record), "transaction": ("transactions", .record),
        "payment": ("payments", .record), "purchase": ("purchases", .record), "charge": ("charges", .record),
        "item": ("items", .record), "merchant": ("merchants", .record), "time": ("times", .record),
        "category": ("categories", .category), "account": ("accounts", .account),
        "subscription": ("subscriptions", .subscription), "budget": ("budgets", .budget), "plan": ("plans", .plan),
    ]
    /// The start of each Russian counted form, longest first where two starts overlap.
    private static let countedStarts: [(String, Counted)] = [
        ("недел", .week), ("месяц", .month), ("год", .year), ("лет", .year), ("час", .hour), ("дн", .day),
        ("день", .day), ("категори", .category), ("подписк", .subscription), ("бюджет", .budget), ("счёт", .account),
        ("счет", .account),
    ]
    /// The words that can follow a year: "2026 года", "the 2026 year".
    private static let yearWords: Set<String> = ["год", "года", "году", "годом", "годе", "year"]
    /// The words that can stand before a year: "in 2026", "в 2026". A month name can stand there too.
    private static let yearLeads: Set<String> = [
        "in", "during", "since", "until", "by", "from", "year", "в", "с", "за", "до", "январь", "январе", "февраль",
        "феврале", "март", "марте", "апрель", "апреле", "май", "мае", "июнь", "июне", "июль", "июле", "август",
        "августе", "сентябрь", "сентябре", "октябрь", "октябре", "ноябрь", "ноябре", "декабрь", "декабре",
    ]
    /// The endings of a Russian number in digits: "3-х месяцев", "1-го ноября".
    private static let numberEndings: Set<String> = ["х", "м", "мя", "ми", "ти", "го", "е", "й", "я"]
    /// A day number before or after its month. "may" stays out: it is also an ordinary verb.
    private static let months: Set<String> = [
        "january", "february", "march", "april", "june", "july", "august", "september", "october", "november",
        "december", "января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября",
        "ноября", "декабря",
    ]
    /// The Russian forms that follow a counted number. Whole words only; the instrumental singular stays out,
    /// because "1500 платежом" states an amount.
    private static let countedForms: Set<String> = [
        "день", "дня", "дней", "дни", "днях", "дням", "неделя", "недели", "недель", "неделю", "неделях", "неделям",
        "месяц", "месяца", "месяцев", "месяцах", "месяцам", "год", "года", "лет", "годах", "годам", "час", "часа",
        "часов", "часах", "запись", "записи", "записей", "записях", "записям", "операция", "операции", "операций",
        "операциях", "операциям", "транзакция", "транзакции", "транзакций", "транзакциях", "платёж", "платеж",
        "платежа", "платежей", "платежах", "платежам", "покупка", "покупки", "покупок", "покупках", "покупкам",
        "покупку", "категория", "категории", "категорий", "категориях", "категориям", "категорию", "счёт", "счет",
        "счёта", "счета", "счетов", "счётах", "счетах", "подписка", "подписки", "подписок", "подписках",
        "подпискам", "подписку", "бюджет", "бюджета", "бюджетов", "бюджетах", "бюджетам", "списание", "списания",
        "списаний", "списаниях", "раз", "раза",
    ]
    /// An upper-case ISO code is a currency in any run. Lower-case codes are ordinary words, such as "all" or "try".
    private static let isoCodes = Set(Locale.Currency.isoCurrencies.map(\.identifier))

    init(values: [NativeConversationValue], context: NativeConversationContext, window: NativeSpendingWindow) {
        let records = context.records
        self.values = Dictionary(uniqueKeysWithValues: values.map { ($0.id, $0) })
        self.records = Dictionary(uniqueKeysWithValues: records.map { ($0.id, $0) })
        currencies = Set(values.map(\.money.currency.code) + records.map(\.amount.currency.code))
        let dates =
            [window.previous.start, window.previous.end, window.current.start, window.current.end]
            + records.map(\.date) + context.budgets.flatMap { [$0.period.start, $0.period.end] }
            + (context.subscriptions + context.planned).map(\.date)
        let first = dates.min() ?? window.current.start, last = dates.max() ?? window.current.end
        let days = first.days(to: last) + 1
        func named(_ kinds: Set<NativeConversationValueKind>) -> Int {
            Set(values.filter { kinds.contains($0.kind) }.map(\.name)).count
        }
        years = first.year...last.year
        limits = [
            .day: days, .week: (days + 6) / 7, .month: (days + 27) / 28, .year: (days + 364) / 365, .hour: days * 24,
            .record: records.count + context.subscriptions.count + context.planned.count,
            .category: max(
                context.categories.count, named([.spendingCurrent, .spendingPrevious, .spendingChange])),
            .account: max(context.accounts.count, named([.balance])),
            .subscription: context.subscriptions.count, .budget: context.budgets.count,
            .plan: context.planned.count,
        ]
    }

    func sentence(_ sentence: NativeConversationReply.Sentence) throws -> NativeConversationSentence {
        guard !sentence.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw NativeAnalysisFailure.invalidOutput
        }
        var parts: [NativeConversationSentence.Part] = []
        var evidence: [NativeConversationSentence.Evidence] = []
        var rest = Substring(sentence.text)
        while let open = rest.firstIndex(of: "{") {
            try appendText(rest[..<open], to: &parts)
            let tail = rest[rest.index(after: open)...]
            guard let close = tail.firstIndex(of: "}") else { throw NativeAnalysisFailure.unverifiedAmount }
            let id = String(tail[..<close])
            if let value = values[id] {
                parts.append(.amount(value.money))
                evidence.append(.value(value))
            } else if let record = records[id] {
                parts.append(.amount(record.amount))
                evidence.append(.record(record))
            } else {
                throw NativeAnalysisFailure.unverifiedAmount
            }
            rest = tail[tail.index(after: close)...]
        }
        try appendText(rest, to: &parts)
        for id in sentence.evidence {
            if let value = values[id] {
                evidence.append(.value(value))
            } else if let record = records[id] {
                evidence.append(.record(record))
            } else {
                throw NativeAnalysisFailure.invalidOutput
            }
        }
        var unique: [NativeConversationSentence.Evidence] = []
        for item in evidence where !unique.contains(item) { unique.append(item) }
        return .init(parts: parts, evidence: unique)
    }

    private func appendText(_ text: Substring, to parts: inout [NativeConversationSentence.Part]) throws {
        guard !text.isEmpty else { return }
        guard !containsAmount(text) else { throw NativeAnalysisFailure.unverifiedAmount }
        parts.append(.text(String(text)))
    }

    private func containsAmount(_ text: Substring) -> Bool {
        if text.contains("}") || containsUncountedNumber(text) { return true }
        if text.unicodeScalars.contains(where: { $0.properties.generalCategory == .currencySymbol }) { return true }
        return text.split(whereSeparator: { !$0.isLetter }).contains { word in
            let lower = word.lowercased()
            return Self.isoCodes.contains(String(word)) || currencies.contains(lower.uppercased())
                || Self.exactWords.contains(lower) || Self.wordParts.contains { lower.contains($0) }
                || Self.wordStarts.contains { lower.hasPrefix($0) } || Self.numberWords.contains(lower)
                || Self.numberStarts.contains { lower.hasPrefix($0) }
        }
    }

    /// A number in digits passes only in four forms. A date of the input (2026-11-01). A year inside the dates of
    /// the context, after a word that leads to a year or before a word for a year ("in 2026", "2026 года"). A day
    /// beside its month ("1 ноября", "November 1"). A whole number before the word
    /// that it counts ("3 days", "2 категории", "3-х месяцев", "3 of 5 records"), when the context holds that
    /// many. Any other number can be an amount.
    private func containsUncountedNumber(_ text: Substring) -> Bool {
        let plain = text.replacing(#/\b[0-9]{4}-[0-9]{2}-[0-9]{2}\b/#, with: " ")
        var rest = Substring(plain)
        while let start = rest.firstIndex(where: \.isNumber) {
            let digits = rest[start...].prefix(while: \.isNumber)
            var tail = rest[digits.endIndex...]
            if let gap = tail.first, gap == " " || gap == "\u{00A0}" || gap == "-" { tail = tail.dropFirst() }
            var unit = tail.prefix(while: \.isLetter).lowercased()
            let afterUnit = tail.dropFirst(unit.count)
            if rest[digits.endIndex...].first == "-", Self.numberEndings.contains(unit), afterUnit.first == " " {
                tail = afterUnit.dropFirst()
                unit = tail.prefix(while: \.isLetter).lowercased()
            }
            let before = plain[..<start]
            let joined = before.last?.isLetter == true
            guard !joined, digits.count <= 4, digits.allSatisfy(\.isASCII), let count = Int(digits) else { return true }
            let kind = Self.kind(of: unit, count: count)
            // The word before a year, past a day and its comma: "September 1, 2026".
            let lead = String(
                before.reversed().drop(while: { $0 == " " || $0 == "," || $0.isNumber }).prefix(while: \.isLetter)
                    .reversed()
            ).lowercased()
            let dated = Self.yearLeads.contains(lead) || Self.months.contains(lead)
            let year =
                digits.count == 4 && years.contains(count)
                && (Self.yearWords.contains(unit) || (kind == nil && dated))
            let previous = String(
                before.reversed().drop(while: { $0 == " " || $0 == "\u{00A0}" }).prefix(while: \.isLetter).reversed()
            )
            .lowercased()
            let day = (1...31).contains(count) && (Self.months.contains(unit) || Self.months.contains(previous))
            let counted = kind.map { count <= limits[$0, default: 0] } ?? false
            guard year || day || counted || isPart(count, unit: unit, rest: tail.dropFirst(unit.count)) else {
                return true
            }
            rest = tail
        }
        return false
    }

    /// "3 of 5 records": the first number is a part of the second, and the second must be a count that the context
    /// holds. A year or a day after "of" does not make the first number a part.
    private func isPart(_ count: Int, unit: String, rest: Substring) -> Bool {
        guard unit == "of" || unit == "из" else { return false }
        let tail = rest.drop(while: { $0 == " " })
        let digits = tail.prefix(while: \.isNumber)
        guard let whole = Int(digits), count <= whole else { return false }
        let word = tail.dropFirst(digits.count).drop(while: { $0 == " " || $0 == "\u{00A0}" }).prefix(while: \.isLetter)
        guard let kind = Self.kind(of: word.lowercased(), count: whole) else { return false }
        return whole <= limits[kind, default: 0]
    }

}

extension NativeConversationAmountCheck {
    private static func kind(of unit: String, count: Int) -> Counted? {
        if let entry = units[unit] { return count == 1 ? entry.kind : nil }
        if let entry = units.values.first(where: { $0.plural == unit }) { return entry.kind }
        guard countedForms.contains(unit) else { return nil }
        return countedStarts.first { unit.hasPrefix($0.0) }?.1 ?? .record
    }
}
