import VeyrandiCore

struct NativeAmountWords: Sendable {
    var exact: Set<String> = []
    var parts: [String] = []
    var starts: [String] = []
    var numbers: Set<String> = []
    var numberStarts: [String] = []
    var counted: [String: NativeConversationAmountCheck.Counted] = [:]
}

extension NativeConversationAmountCheck {
    static let wordsByLanguage: [AppLanguage: NativeAmountWords] = [
        .english: englishAndRussianWords, .russian: englishAndRussianWords,
        .latinAmericanSpanish: spanishAndPortugueseWords, .brazilianPortuguese: spanishAndPortugueseWords,
        .french: frenchAndItalianWords, .italian: frenchAndItalianWords, .german: germanWords,
        .turkish: turkishWords, .japanese: eastAsianWords, .korean: eastAsianWords,
        .simplifiedChinese: eastAsianWords, .traditionalChinese: eastAsianWords, .arabic: arabicWords,
        .indonesian: indonesianWords, .hindi: hindiWords, .vietnamese: vietnameseWords, .thai: thaiWords,
        .polish: polishWords, .ukrainian: ukrainianWords, .dutch: dutchWords,
        .swedish: swedishWords, .danish: danishWords, .norwegian: norwegianWords, .finnish: finnishWords,
        .hebrew: hebrewWords,
    ]

    static let allWords = Array(wordsByLanguage.values)
    static let exactWords = allWords.reduce(into: Set<String>()) { $0.formUnion($1.exact) }
    static let wordParts = Set(allWords.flatMap(\.parts))
    static let wordStarts = Set(allWords.flatMap(\.starts))
    static let numberWords = allWords.reduce(into: Set<String>()) { $0.formUnion($1.numbers) }
    static let numberStarts = Set(allWords.flatMap(\.numberStarts))

    static let countedWords = allWords.reduce(into: [String: Counted]()) { $0.merge($1.counted) { first, _ in first } }

    static let ordinaryWords: [AppLanguage: Set<String>] = [
        .english: ["bin", "due", "fire", "null", "once", "pond", "seize", "sept", "sex"],
        .french: ["dois", "due", "nul", "sex", "sol"],
        .german: ["bin", "null", "sei", "sex"],
        .norwegian: ["due", "elva", "mil", "sei", "sette", "sol", "sto"],
        .swedish: ["mil", "sol"],
        .danish: ["due", "mil", "sol"],
        .finnish: ["mille"],
        .italian: ["alti", "conto", "mia", "mio", "null", "peso", "sto"],
        .latinAmericanSpanish: ["lima", "ten"],
        .brazilianPortuguese: ["doce", "peso", "sex", "tio"],
        .turkish: ["fire", "seks", "sol", "ten"],
        .polish: ["seks", "ten"],
        .indonesian: ["seks"],
        .dutch: [
            "contributie", "distributie", "dozen", "ononderbroken", "ononderhandelbaar", "onontbeerlijk",
            "onontbeerlijke", "onontkoombaar", "onontkoombare", "onze", "seks", "sept", "ten",
        ],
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
