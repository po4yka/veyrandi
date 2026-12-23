import Foundation
import VeyrandiCore

struct NativeConversationAmountCheck {
    private let language: AppLanguage
    private let values: [String: NativeConversationValue]
    private let records: [String: NativeConversationRecord]
    private let currencies: Set<String>
    private let limits: [Counted: Int]
    private let years: ClosedRange<Int>

    init(
        values: [NativeConversationValue], context: NativeConversationContext, window: NativeSpendingWindow,
        forecast: NativeSubscriptionForecast?, language: AppLanguage
    ) {
        self.language = language
        let records = context.records
        let workValue = values.first { $0.work != nil }
        var byID = Dictionary(uniqueKeysWithValues: values.map { ($0.id, $0) })
        if let workValue { byID["workHours"] = workValue }
        self.values = byID
        self.records = Dictionary(uniqueKeysWithValues: records.map { ($0.id, $0) })
        currencies = Set(values.map(\.money.currency.code) + records.map(\.amount.currency.code))
        let dates =
            [window.previous?.start ?? window.current.start, window.current.end]
            + records.map(\.date) + context.budgets.flatMap { [$0.period.start, $0.period.end] }
            + (context.subscriptions + context.planned).map(\.date)
        let first = dates.min() ?? window.current.start, last = dates.max() ?? window.current.end
        let days = first.days(to: last) + 1
        func named(_ kinds: Set<NativeConversationValueKind>) -> Int {
            Set(values.filter { kinds.contains($0.kind) }.map(\.name)).count
        }
        years = first.year...last.year
        limits = [
            .day: days, .week: (days + 6) / 7, .month: forecast != nil ? 12 : (days + 27) / 28,
            .year: forecast != nil ? 1 : (days + 364) / 365, .hour: workValue == nil ? days * 24 : -1,
            .record: records.count + context.subscriptions.count + context.planned.count,
            .category: max(
                context.categories.count, named([.spendingCurrent, .spendingPrevious, .spendingChange])),
            .account: max(context.accounts.count, named([.balance])),
            .subscription: forecast?.subscriptions ?? context.subscriptions.count, .budget: context.budgets.count,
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
                if id == "workHours", let work = value.work {
                    parts.append(.workHours(work))
                } else {
                    parts.append(.amount(value.money, estimated: value.estimated))
                }
                evidence.append(.value(value))
            } else if let record = records[id] {
                parts.append(.amount(record.amount, estimated: false))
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
                || (language == .latinAmericanSpanish && lower == "once")
        }
    }

    private func containsUncountedNumber(_ text: Substring) -> Bool {
        let plain = Self.joiningSpanishDates(
            String(text.replacing(#/\b[0-9]{4}-[0-9]{2}-[0-9]{2}\b/#, with: " ")))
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

}

extension NativeConversationAmountCheck {
    private func isPart(_ count: Int, unit: String, rest: Substring) -> Bool {
        guard unit == "of" || unit == "из" || unit == "de" else { return false }
        let tail = rest.drop(while: { $0 == " " })
        let digits = tail.prefix(while: \.isNumber)
        guard let whole = Int(digits), count <= whole else { return false }
        let word = tail.dropFirst(digits.count).drop(while: { $0 == " " || $0 == "\u{00A0}" }).prefix(while: \.isLetter)
        guard let kind = Self.kind(of: word.lowercased(), count: whole) else { return false }
        return whole <= limits[kind, default: 0]
    }

    private static func kind(of unit: String, count: Int) -> Counted? {
        if let entry = units[unit] { return count == 1 ? entry.kind : nil }
        if let entry = units.values.first(where: { $0.plural == unit }) { return entry.kind }
        guard countedForms.contains(unit) else { return nil }
        return countedStarts.first { unit.hasPrefix($0.0) }?.1 ?? .record
    }
}

extension NativeConversationAmountCheck {
    private static let exactWords: Set<String> = [
        "dollar", "dollars", "euro", "euros", "pound", "pounds", "lari", "ruble", "rubles", "rouble", "roubles",
        "cent", "cents", "buck", "bucks", "yen", "yuan", "bn", "mn", "евро", "лари", "иен", "йен", "юань", "юаней",
        "млн", "млрд", "трлн", "тыс", "руб", "долл", "коп", "dólar", "dólares", "peso", "pesos", "sol", "soles",
        "centavo", "centavos", "céntimo", "céntimos", "mil", "miles", "boliviano", "bolivianos", "guaraní",
        "guaraníes", "quetzal", "quetzales", "colones", "lempira", "lempiras", "córdoba", "córdobas", "bolívar",
        "bolívares", "balboa", "balboas", "reales",
    ]
    private static let wordParts = [
        "hundred", "thousand", "million", "billion", "trillion", "тысяч", "миллион", "миллиард", "триллион", "рубл",
        "доллар", "millón", "millon", "billón", "billon",
    ]
    private static let wordStarts = ["сотн", "фунт", "копе", "центов", "десятк", "дюжин"]
    private static let numberWords: Set<String> = [
        "zero", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
        "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty", "thirty",
        "forty", "fifty", "sixty", "seventy", "eighty", "ninety", "dozen", "dozens",
        "ноль", "нуль", "ноля", "нуля", "два", "две", "двух", "двум", "двумя", "три", "трёх", "трех", "трём", "трем",
        "тремя", "четыре", "четырёх", "четырех", "четырём", "четырем", "четырьмя", "пять", "пяти", "пятью",
        "шесть", "шести", "шестью", "семь", "семи", "восемь", "восьми", "восемью", "восьмью", "девять", "девяти",
        "девятью", "десять", "десяти", "десятью", "сорок", "сорока", "девяносто", "девяноста", "сто", "ста",
        "полтора", "полторы", "полутора",
        "cero", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve", "diez", "doce", "trece",
        "catorce", "quince", "veinte", "treinta", "cuarenta", "cincuenta", "sesenta", "setenta", "ochenta",
        "noventa", "cien", "ciento", "quinientos", "quinientas", "docena", "docenas",
    ]
    private static let numberStarts = [
        "одиннадцат", "двенадцат", "тринадцат", "четырнадцат", "пятнадцат", "шестнадцат", "семнадцат",
        "восемнадцат", "девятнадцат", "двадцат", "тридцат", "пятьдесят", "пятидесят", "шестьдесят", "шестидесят",
        "семьдесят", "семидесят", "восемьдесят", "восьмидесят", "двести", "двухсот", "двумстам", "триста", "трёхсот",
        "трехсот", "четыреста", "четырёхсот", "четырехсот", "пятьсот", "пятисот", "шестьсот", "шестисот", "семьсот",
        "семисот", "восемьсот", "восьмисот", "девятьсот", "девятисот", "dieci", "veinti", "doscient", "trescient",
        "cuatrocient", "seiscient", "setecient", "ochocient", "novecient",
    ]
    private enum Counted { case day, week, month, year, hour, record, category, account, subscription, budget, plan }
    private static let units: [String: (plural: String, kind: Counted)] = [
        "day": ("days", .day), "week": ("weeks", .week), "month": ("months", .month), "year": ("years", .year),
        "hour": ("hours", .hour), "record": ("records", .record), "transaction": ("transactions", .record),
        "payment": ("payments", .record), "purchase": ("purchases", .record), "charge": ("charges", .record),
        "item": ("items", .record), "merchant": ("merchants", .record), "time": ("times", .record),
        "category": ("categories", .category), "account": ("accounts", .account),
        "subscription": ("subscriptions", .subscription), "budget": ("budgets", .budget), "plan": ("plans", .plan),
        "día": ("días", .day), "semana": ("semanas", .week), "mes": ("meses", .month), "año": ("años", .year),
        "hora": ("horas", .hour), "registro": ("registros", .record), "transacción": ("transacciones", .record),
        "pago": ("pagos", .record), "compra": ("compras", .record), "cargo": ("cargos", .record),
        "artículo": ("artículos", .record), "comercio": ("comercios", .record), "vez": ("veces", .record),
        "categoría": ("categorías", .category), "cuenta": ("cuentas", .account),
        "suscripción": ("suscripciones", .subscription), "presupuesto": ("presupuestos", .budget),
    ]
    private static let countedStarts: [(String, Counted)] = [
        ("недел", .week), ("месяц", .month), ("год", .year), ("лет", .year), ("час", .hour), ("дн", .day),
        ("день", .day), ("категори", .category), ("подписк", .subscription), ("бюджет", .budget), ("счёт", .account),
        ("счет", .account), ("plan", .plan),
    ]
    private static let yearWords: Set<String> = ["год", "года", "году", "годом", "годе", "year", "año"]
    private static let yearLeads: Set<String> = [
        "in", "during", "since", "until", "by", "from", "year", "в", "с", "за", "до", "январь", "январе", "февраль",
        "феврале", "март", "марте", "апрель", "апреле", "май", "мае", "июнь", "июне", "июль", "июле", "август",
        "августе", "сентябрь", "сентябре", "октябрь", "октябре", "ноябрь", "ноябре", "декабрь", "декабре",
        "en", "desde", "hasta", "durante", "año",
    ]
    private static let numberEndings: Set<String> = ["х", "м", "мя", "ми", "ти", "го", "е", "й", "я"]
    private static let months: Set<String> = [
        "january", "february", "march", "april", "june", "july", "august", "september", "october", "november",
        "december", "января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября",
        "ноября", "декабря", "enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto",
        "septiembre", "setiembre", "octubre", "noviembre", "diciembre",
    ]
    private static let countedForms: Set<String> = [
        "день", "дня", "дней", "дни", "днях", "дням", "неделя", "недели", "недель", "неделю", "неделях", "неделям",
        "месяц", "месяца", "месяцев", "месяцах", "месяцам", "год", "года", "лет", "годах", "годам", "час", "часа",
        "часов", "часах", "запись", "записи", "записей", "записях", "записям", "операция", "операции", "операций",
        "операциях", "операциям", "транзакция", "транзакции", "транзакций", "транзакциях", "платёж", "платеж",
        "платежа", "платежей", "платежах", "платежам", "покупка", "покупки", "покупок", "покупках", "покупкам",
        "покупку", "категория", "категории", "категорий", "категориях", "категориям", "категорию", "счёт", "счет",
        "счёта", "счета", "счетов", "счётах", "счетах", "подписка", "подписки", "подписок", "подписках",
        "подпискам", "подписку", "бюджет", "бюджета", "бюджетов", "бюджетах", "бюджетам", "списание", "списания",
        "списаний", "списаниях", "раз", "раза", "planes",
    ]
    private static let isoCodes = Set(Locale.Currency.isoCurrencies.map(\.identifier))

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
