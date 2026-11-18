import Foundation
import VeyrandiCore

/// Splits a sentence into text and amounts, and refuses any amount that the app did not calculate.
struct NativeConversationAmountCheck {
    private let values: [String: NativeConversationValue]
    private let records: [String: NativeConversationRecord]
    private let currencies: Set<String>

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
    /// What a number in digits can count, singular to plural. The form must agree with the number, so
    /// "a 900 payment" is refused while "3 payments" passes.
    private static let units: [String: String] = [
        "day": "days", "week": "weeks", "month": "months", "year": "years", "hour": "hours", "record": "records",
        "transaction": "transactions", "payment": "payments", "purchase": "purchases", "category": "categories",
        "account": "accounts", "subscription": "subscriptions", "budget": "budgets", "charge": "charges",
        "item": "items", "merchant": "merchants", "goal": "goals", "plan": "plans", "time": "times",
    ]
    /// A day number before its month. "may" stays out: it is also an ordinary verb.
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

    init(values: [NativeConversationValue], records: [NativeConversationRecord]) {
        self.values = Dictionary(uniqueKeysWithValues: values.map { ($0.id, $0) })
        self.records = Dictionary(uniqueKeysWithValues: records.map { ($0.id, $0) })
        currencies = Set(values.map(\.money.currency.code) + records.map(\.amount.currency.code))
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

    /// A number in digits is a count or a period only as a date of the input (2026-11-01) or as a whole number of
    /// at most four digits before the word that it counts ("3 days", "2 категории", "3 of 5 records") or before
    /// its month. Any other number can be an amount.
    private func containsUncountedNumber(_ text: Substring) -> Bool {
        let plain = text.replacing(#/\b[0-9]{4}-[0-9]{2}-[0-9]{2}\b/#, with: " ")
        var rest = Substring(plain)
        while let start = rest.firstIndex(where: \.isNumber) {
            let digits = rest[start...].prefix(while: \.isNumber)
            var tail = rest[digits.endIndex...]
            if let gap = tail.first, gap == " " || gap == "\u{00A0}" || gap == "-" { tail = tail.dropFirst() }
            let unit = tail.prefix(while: \.isLetter).lowercased()
            let joined = start > plain.startIndex && plain[plain.index(before: start)].isLetter
            guard !joined, digits.count <= 4, digits.allSatisfy(\.isASCII), let count = Int(digits) else { return true }
            let next = tail.dropFirst(unit.count).drop(while: { $0 == " " }).first
            let counted =
                count == 1 ? Self.units[unit] != nil : Self.units.values.contains(unit)
            let part = (unit == "of" || unit == "из") && next?.isNumber == true
            guard counted || part || Self.countedForms.contains(unit) || (count <= 31 && Self.months.contains(unit))
            else { return true }
            rest = tail
        }
        return false
    }
}
