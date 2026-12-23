import VeyrandiCore

struct NativeAmountWords: Sendable {
    var exact: Set<String> = []
    var parts: [String] = []
    var starts: [String] = []
    var numbers: Set<String> = []
    var numberStarts: [String] = []
}

extension NativeConversationAmountCheck {
    static func words(of language: AppLanguage) -> NativeAmountWords {
        switch language {
        case .english, .russian: englishAndRussianWords
        case .latinAmericanSpanish, .brazilianPortuguese: spanishAndPortugueseWords
        case .french, .italian: frenchAndItalianWords
        case .german: germanWords
        case .turkish: turkishWords
        case .japanese, .korean, .simplifiedChinese, .traditionalChinese: eastAsianWords
        }
    }

    static let allWords = AppLanguage.allCases.map(words(of:))
    static let exactWords = allWords.reduce(into: Set<String>()) { $0.formUnion($1.exact) }
    static let wordParts = Set(allWords.flatMap(\.parts))
    static let wordStarts = Set(allWords.flatMap(\.starts))
    static let numberWords = allWords.reduce(into: Set<String>()) { $0.formUnion($1.numbers) }
    static let numberStarts = Set(allWords.flatMap(\.numberStarts))

    static let ordinaryWords: [AppLanguage: Set<String>] = [
        .english: ["bin", "due", "once", "seize", "sept"],
        .french: ["dois", "due", "sol"],
        .german: ["bin", "sei"],
        .italian: ["alti", "conto", "mio", "peso"],
        .latinAmericanSpanish: ["ten"],
        .brazilianPortuguese: ["doce", "peso"],
        .turkish: ["sol", "ten"],
    ]
}

extension NativeConversationAmountCheck {
    private static let englishAndRussianWords = NativeAmountWords(
        exact: [
            "dollar", "dollars", "euro", "euros", "pound", "pounds", "lari", "ruble", "rubles", "rouble", "roubles",
            "cent", "cents", "buck", "bucks", "yen", "yuan", "bn", "mn", "евро", "лари", "иен", "йен", "юань",
            "юаней", "млн", "млрд", "трлн", "тыс", "руб", "долл", "коп",
        ],
        parts: [
            "hundred", "thousand", "million", "billion", "trillion", "тысяч", "миллион", "миллиард", "триллион",
            "рубл", "доллар",
        ],
        starts: ["сотн", "фунт", "копе", "центов", "десятк", "дюжин"],
        numbers: [
            "zero", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
            "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty", "thirty",
            "forty", "fifty", "sixty", "seventy", "eighty", "ninety", "dozen", "dozens",
            "ноль", "нуль", "ноля", "нуля", "два", "две", "двух", "двум", "двумя", "три", "трёх", "трех", "трём",
            "трем", "тремя", "четыре", "четырёх", "четырех", "четырём", "четырем", "четырьмя", "пять", "пяти",
            "пятью", "шесть", "шести", "шестью", "семь", "семи", "восемь", "восьми", "восемью", "восьмью",
            "девять", "девяти", "девятью", "десять", "десяти", "десятью", "сорок", "сорока", "девяносто",
            "девяноста", "сто", "ста", "полтора", "полторы", "полутора",
        ],
        numberStarts: [
            "одиннадцат", "двенадцат", "тринадцат", "четырнадцат", "пятнадцат", "шестнадцат", "семнадцат",
            "восемнадцат", "девятнадцат", "двадцат", "тридцат", "пятьдесят", "пятидесят", "шестьдесят",
            "шестидесят", "семьдесят", "семидесят", "восемьдесят", "восьмидесят", "двести", "двухсот", "двумстам",
            "триста", "трёхсот", "трехсот", "четыреста", "четырёхсот", "четырехсот", "пятьсот", "пятисот",
            "шестьсот", "шестисот", "семьсот", "семисот", "восемьсот", "восьмисот", "девятьсот", "девятисот",
        ])
}
