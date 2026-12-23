extension NativeConversationAmountCheck {
    static let germanWords = NativeAmountWords(
        exact: ["franken", "rappen", "rubel", "mio", "mrd", "tsd"],
        parts: [
            "hundert", "tausend", "milliard", "zwanzig", "dreißig", "dreissig", "vierzig", "fünfzig", "sechzig",
            "siebzig", "achtzig", "neunzig",
        ],
        starts: ["pfund", "dutzend"],
        numbers: [
            "zwei", "drei", "vier", "fünf", "sechs", "sieben", "acht", "neun", "zehn", "elf", "zwölf", "dreizehn",
            "vierzehn", "fünfzehn", "sechzehn", "siebzehn", "achtzehn", "neunzehn", "anderthalb",
        ])

    static let frenchAndItalianWords = NativeAmountWords(
        exact: [
            "franc", "francs", "centime", "centimes", "millier", "milliers", "centaine", "centaines", "dizaine",
            "dizaines", "douzaine", "douzaines", "dollaro", "dollari", "sterlina", "sterline", "rublo", "rubli",
            "franco", "franchi", "centesimo", "centesimi", "mln", "mld",
        ],
        parts: ["milion", "miliard"],
        starts: ["centinai", "migliai", "dozzin"],
        numbers: [
            "zéro", "deux", "trois", "quatre", "cinq", "sept", "huit", "neuf", "dix", "onze", "douze", "treize",
            "quatorze", "quinze", "seize", "vingt", "vingts", "trente", "quarante", "cinquante", "soixante",
            "septante", "huitante", "nonante", "mille", "due", "tre", "quattro", "cinque", "sei", "sette", "otto",
            "nove", "dieci", "undici", "dodici",
            "tredici", "quattordici", "quindici", "sedici", "diciassette", "diciotto", "diciannove", "venti",
            "ventuno", "ventidue", "ventitré", "ventiquattro", "venticinque", "ventisei", "ventisette", "ventotto",
            "ventinove", "cento", "duecento", "trecento", "quattrocento", "cinquecento", "seicento", "settecento",
            "ottocento", "novecento", "mila", "duemila", "tremila", "quattromila", "cinquemila", "diecimila",
        ],
        numberStarts: [
            "trent", "quaranta", "quarantina",
            "quarantuno", "quarantotto", "cinquant", "sessant", "settant", "ottant", "novant",
        ])

    static let spanishAndPortugueseWords = NativeAmountWords(
        exact: [
            "dólar", "dólares", "peso", "pesos", "sol", "soles", "centavo", "centavos", "céntimo", "céntimos",
            "mil", "miles", "boliviano", "bolivianos", "guaraní", "guaraníes", "quetzal", "quetzales", "colones",
            "lempira", "lempiras", "córdoba", "córdobas", "bolívar", "bolívares", "balboa", "balboas", "reales",
            "reais", "conto", "contos", "libra", "libras",
        ],
        parts: [
            "millón", "millon", "billón", "billon", "dólar", "milhão", "milhões", "bilhão", "bilhões", "trilhão",
            "trilhões", "milhao", "milhoes", "bilhao", "bilhoes",
        ],
        numbers: [
            "cero", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve", "diez", "once", "doce",
            "trece", "catorce", "catorze", "quince", "veinte", "treinta", "cuarenta", "cincuenta", "sesenta", "setenta",
            "ochenta", "noventa", "cien", "ciento", "quinientos", "quinientas", "docena", "docenas", "duzia",
            "dois", "duas", "três", "quatro", "sete", "oito", "nove", "dez", "onze", "doze", "treze", "quatorze",
            "dezesseis", "dezessete", "dezoito", "dezenove", "dezasseis", "dezassete", "dezanove", "vinte",
            "trinta", "quarenta", "cinquenta",
            "sessenta", "oitenta", "cem", "cento", "dezena", "dezenas", "dúzia", "dúzias", "centena", "centenas",
            "centenar", "centenares",
        ],
        numberStarts: [
            "dieci", "veinti", "doscient", "trescient", "cuatrocient", "seiscient", "setecient", "ochocient",
            "novecient", "duzent", "trezent", "quatrocent", "quinhent", "seiscent", "setecent", "oitocent",
            "novecent", "milhar",
        ])

    static let turkishWords = NativeAmountWords(
        exact: [
            "tl", "lira", "dolar", "avro", "sterlin", "kuruş", "bin", "binlerce", "yüzlerce",
        ],
        parts: ["milyon", "milyar", "trilyon"],
        starts: ["lira", "dolar", "avro", "sterlin", "kuruş"],
        numbers: [
            "sifir", "iki", "üç", "dört", "beş", "alti", "yedi", "sekiz", "dokuz", "yirmi", "otuz", "kirk", "elli",
            "altmiş", "yetmiş", "seksen", "doksan", "yüz", "düzine",
        ],
        numberStarts: ["yirmi", "otuz", "seksen", "doksan"])

    static let eastAsianWords = NativeAmountWords(
        parts: [
            "美元", "欧元", "日元", "韩元", "加元", "澳元", "港元", "港币", "人民币", "卢布", "英镑", "日圆", "泰铢",
            "台币", "美金", "瑞郎", "新币", "円", "万", "億", "兆", "ドル", "ユーロ", "ポンド", "ルーブル", "ウォン",
            "ラリ", "フラン", "ゼロ",
        ],
        starts: ["달러", "유로", "위안", "파운드"])
}
