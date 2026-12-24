import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    private static let symbols: [Character: String] = [
        "€": "EUR", "$": "USD", "₽": "RUB", "£": "GBP", "₾": "GEL", "₺": "TRY", "₴": "UAH", "₩": "KRW", "￦": "KRW",
        "₫": "VND", "฿": "THB", "₹": "INR", "₪": "ILS",
    ]
    private static let isoCodes = Set(Locale.Currency.isoCurrencies.map(\.identifier))
    private static let wordCodes: Set<String> = ["ALL", "TOP", "CUP", "PEN", "MOP", "COP", "BAM", "MAD", "SOS", "BOB"]
    private static let pesoCodes: Set<String> = ["ARS", "CLP", "COP", "CUP", "DOP", "MXN", "PHP", "UYU"]

    private static let marks: [(word: String, code: String)] =
        [
            ("NT$", "TWD"), ("HK$", "HKD"), ("US$", "USD"), ("R$", "BRL"), ("S/", "PEN"), ("NTD", "TWD"),
            ("Rp", "IDR"), ("Rp.", "IDR"), ("rp", "IDR"), ("rp.", "IDR"), ("RP", "IDR"), ("RP.", "IDR"),
        ] + rupeeMarks.map { ($0, "INR") }

    private static let rupeeMarks = ["Rs.", "Rs", "RS.", "RS", "rs.", "rs", "रु.", "रु", "रू.", "रू"]

    static let rupeeHomes: Set<String> = ["INR", "NPR", "PKR", "LKR", "MUR", "SCR"]
    private static let rupeeWords: Set<String> = ["rs", "रु", "रू", "रुपये", "रुपए", "रुपया", "रुपयों", "रूपये", "रूपए"]

    private static let chineseCurrencies: [(word: String, code: String)] = [
        ("人民币", "CNY"), ("人民幣", "CNY"), ("日元", "JPY"), ("日圓", "JPY"), ("日幣", "JPY"), ("美元", "USD"),
        ("美金", "USD"), ("欧元", "EUR"), ("歐元", "EUR"), ("港币", "HKD"), ("港幣", "HKD"), ("港元", "HKD"),
        ("英镑", "GBP"), ("英鎊", "GBP"), ("卢布", "RUB"), ("盧布", "RUB"), ("澳元", "AUD"), ("加元", "CAD"),
        ("韩元", "KRW"), ("泰铢", "THB"), ("新台币", "TWD"), ("新台幣", "TWD"), ("新臺幣", "TWD"), ("台币", "TWD"),
        ("台幣", "TWD"), ("臺幣", "TWD"), ("新加坡元", "SGD"), ("新币", "SGD"), ("瑞郎", "CHF"),
    ]

    private static let japaneseCurrencies: [(word: String, code: String)] = [
        ("円", "JPY"), ("ドル", "USD"), ("ユーロ", "EUR"), ("ポンド", "GBP"), ("ウォン", "KRW"),
    ]

    private static let vietnameseCurrencies: [(word: String, code: String)] = [("đô la", "USD"), ("đô Mỹ", "USD")]

    private static let currencyWords: [String: Set<String>] = [
        "EUR": ["eur", "euro", "euros", "евро", "avro", "यूरो"],
        "USD": [
            "usd", "dollar", "dollars", "dolara", "dolary", "dolarów", "dollaro", "dollari", "доллар", "доллара",
            "долларов", "dólar", "dólares",
            "dolar", "dolares", "đô", "डॉलर",
        ],
        "RUB": ["rub", "руб", "рубль", "рубля", "рублей", "р", "rouble", "roubles", "rublo", "rubli", "rubel"],
        "GEL": ["gel", "lari", "лари"],
        "GBP": [
            "gbp", "pound", "pounds", "funt", "funty", "funtów", "funta", "sterlina", "sterline", "libra", "libras",
            "sterlin", "पाउंड", "पौंड",
        ],
        "PLN": [
            "pln", "zł", "zl", "złoty", "złote", "złotych", "złotego", "złotówka", "złotówki", "złotówek",
            "złotówkę", "złotym", "złotymi",
        ],
        "CHF": ["chf", "franken", "frank", "franki", "franków", "franka"],
        "TRY": ["tl"],
        "KRW": ["krw"],
        "IDR": ["idr", "rupiah"],
        "VND": ["vnd", "vnđ", "đ", "đồng"],
        "PEN": ["sol", "soles"],
        "BOB": ["boliviano", "bolivianos"],
        "PYG": ["guaraní", "guaraníes"],
        "GTQ": ["quetzal", "quetzales"],
        "CRC": ["colón", "colones"],
        "HNL": ["lempira", "lempiras"],
        "NIO": ["córdoba", "córdobas"],
        "VES": ["bolívar", "bolívares"],
        "PAB": ["balboa", "balboas"],
        "BRL": ["brl", "reais", "reales"],
        unknownCurrencyCode: [
            "fr", "franc", "francs", "lei", "lira", "yen", "yuan", "rupee", "rupees", "korona", "korony",
            "koron",
        ],
    ]

    static func currencyBefore(
        _ index: String.Index, in text: String, home: String?
    ) -> (start: String.Index, code: String)? {
        var cursor = index
        if cursor > text.startIndex, [" ", "\u{3000}"].contains(text[text.index(before: cursor)]) {
            cursor = text.index(before: cursor)
        }
        guard cursor > text.startIndex else { return nil }
        if let named = namedCurrency(before: cursor, in: text) { return named }
        if let krone = norwegianCurrencyBefore(cursor, in: text, home: home) { return krone }
        let symbolIndex = text.index(before: cursor)
        if let code = symbolCode(text[symbolIndex], home: home) { return (symbolIndex, code) }
        let word = text[..<cursor].reversed().prefix { NativeEastAsianText.joinsWords($0) }
        if String(word.reversed()) == "TL" { return (text.index(cursor, offsetBy: -2), "TRY") }
        guard word.count == 3 else { return nil }
        let start = text.index(cursor, offsetBy: -3)
        let code = String(text[start..<cursor])
        guard isCode(code, home: home) else { return nil }
        return (start, code)
    }

    static func currencyAfter(
        _ index: String.Index, in text: String, home: String?, language: String? = nil
    ) -> (end: String.Index, code: String)? {
        var cursor = index
        while cursor < text.endIndex, [" ", "\u{00A0}", "\u{202F}", "\u{3000}"].contains(text[cursor]) {
            cursor = text.index(after: cursor)
        }
        guard cursor < text.endIndex else { return nil }
        if let code = symbolCode(text[cursor], home: home) { return (text.index(after: cursor), code) }
        let named =
            unspacedCurrency(cursor, in: text, home: home) ?? norwegianCurrencyAfter(cursor, in: text, home: home)
        if let named { return named }
        let arabic = NativeArabicText.currency(at: text[cursor...], home: home, unknown: unknownCurrencyCode)
        if let script = arabic ?? NativeHebrewText.currency(at: text[cursor...], unknown: unknownCurrencyCode) {
            return script
        }
        let word = text[cursor...].prefix { NativeEastAsianText.joinsWords($0) }
        guard !word.isEmpty else { return nil }
        let code: String
        if word == "NTD" {
            code = "TWD"
        } else if let known = currencyWord(word.caseKey, home: home, language: language) {
            code = known
        } else if word.count == 3, isCode(String(word), home: home) {
            code = String(word)
        } else {
            return nil
        }
        var end = word.endIndex
        if end < text.endIndex, text[end] == "." { end = text.index(after: end) }
        return (end, code)
    }

    private static func isCode(_ word: String, home: String?) -> Bool {
        word == word.uppercased() && isoCodes.contains(word) && (!wordCodes.contains(word) || word == home)
    }

    private static func namedCurrency(
        before cursor: String.Index, in text: String
    ) -> (start: String.Index, code: String)? {
        let head = text[..<cursor]
        let known = marks + chineseCurrencies + NativeArabicText.marks + NativeHebrewText.marks
        guard let named = known.first(where: { head.hasSuffix($0.word) }) else { return nil }
        let start = text.index(cursor, offsetBy: -named.word.count)
        let bounded = named.word.first?.isASCII == true || named.code == "INR"
        if bounded, NativeEastAsianText.joinsWords(text[..<start].last) { return nil }
        return (start, named.code)
    }

    private static func unspacedCurrency(
        _ start: String.Index, in text: String, home: String?
    ) -> (end: String.Index, code: String)? {
        let tail = text[start...]
        func end(_ word: String) -> String.Index { text.index(start, offsetBy: word.count) }
        let written = chineseCurrencies + japaneseCurrencies + vietnameseCurrencies + NativeThaiText.currencies
        if let named = written.first(where: { tail.hasPrefix($0.word) }) {
            return (end(named.word), named.code)
        }
        guard let word = ["块钱", "塊錢", "元", "圓", "块", "塊"].first(where: { tail.hasPrefix($0) }) else { return nil }
        let goods = "蛋糕糖肉豆饼砖石布表地巧餅磚錶"
        if word == "块" || word == "塊", tail.dropFirst().first.map({ goods.contains($0) }) == true { return nil }
        let local = home.flatMap { ["CNY", "TWD", "HKD", "MOP"].contains($0) ? $0 : nil }
        return (end(word), local ?? unknownCurrencyCode)
    }

    private static func symbolCode(_ character: Character, home: String?) -> String? {
        if let home {
            if character == "$", pesoCodes.contains(home) || ["TWD", "HKD"].contains(home) { return home }
            if character == "¥" || character == "￥", ["CNY", "JPY"].contains(home) { return home }
        }
        if let code = symbols[character] { return code }
        let currencySymbol = character.unicodeScalars.first?.properties.generalCategory == .currencySymbol
        return currencySymbol ? unknownCurrencyCode : nil
    }

    private static func currencyWord(_ word: String, home: String?, language: String?) -> String? {
        if word == "peso" || word == "pesos" {
            return home.flatMap { pesoCodes.contains($0) ? $0 : nil } ?? unknownCurrencyCode
        }
        if word == "lira", home == "TRY" { return "TRY" }
        if let code = swedishCurrency(word, home: home) { return code }
        let rupeeHome = home.flatMap { rupeeHomes.contains($0) ? $0 : nil }
        if rupeeWords.contains(word) { return rupeeHome ?? "INR" }
        if word == "rupee" || word == "rupees", let rupeeHome { return rupeeHome }
        if word == "real", home == "BRL" || language == "pt" { return "BRL" }
        if ["frank", "franki", "franka", "franków"].contains(word), language != "pl" { return nil }
        return currencyWords.first { $0.value.contains(word) }?.key
            ?? ukrainianCurrencyWords.first { $0.value.contains(word) }?.key
            ?? finnishCurrencyWords.first { $0.value.contains(word) }?.key
    }
}
