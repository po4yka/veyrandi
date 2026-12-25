import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    static let finnishRepeatWords: [(spaced: String, unspaced: String, rule: NativeCaptureRepeat)] = [
        ("säännöllisesti|silloin tällöin|muutaman viikon välein", "(?!)", .unclear),
        ("joka kuukausi|kuukausittain|kerran kuussa|kerran kuukaudessa|kuukaudessa", "(?!)", .monthly),
        ("joka viikko|viikoittain|viikottain|kerran viikossa|viikossa", "(?!)", .weekly),
        ("joka vuosi|vuosittain|kerran vuodessa|vuodessa", "(?!)", .yearly),
    ]
    static let finnishTotalWords = "yhteensä|loppusumma|maksettava(?:a)?|summa"
    static let finnishInvoiceWords = "lasku|eräpäivä|maksettavaa"
    static let finnishBalanceWords = "käytettävissä|tilin saldo"
    static let finnishIncomeWords =
        #"palkk\p{L}*|tulot?|tuloa|sain|saimme|saatu|(?:veron)?palautu(?:s|kset|ksen|sta)|hyvitys|"#
        + #"hyvitystä|bonus\p{L}*|eläke|eläkettä|opintotuki|opintotukea|"#
    static let finnishFillerWords = "|maksoin|maksettu|maksoi|ostin|ostettu|käytin|noin|hintaan|yhteensä"
    static let finnishJoiners = "|ja|sekä|sitten"

    static let finnishCurrencyWords: [String: Set<String>] = [
        "EUR": [
            "euroa", "euron", "eurot", "euroja", "eurolla", "euroon", "eurosta", "eurossa", "eurolle", "eurona",
        ],
        "USD": ["dollari", "dollaria", "dollarin", "dollarit", "dollarilla"],
        "GBP": ["punta", "puntaa", "punnan", "punnat"],
        "RUB": ["rupla", "ruplaa", "ruplan", "ruplat"],
        "JPY": ["jeni", "jeniä", "jenin", "jenit"],
        unknownCurrencyCode: ["kruunu", "kruunua", "kruunun", "kruunut", "frangi", "frangin", "frangit"],
    ]

    static func addFinnishDates(_ add: DateRule, reading: Reading) {
        let stems = [
            "tammi", "helmi", "maalis", "huhti", "touko", "kesä", "heinä", "elo", "syys", "loka", "marras", "joulu",
        ]
        let names = "(" + stems.joined(separator: "|") + ")"
        let year = #"[\s\u00A0]+(?:vuonna[\s\u00A0]+)?((?:19|20)\d{2})(?!\d)"#
        let dayFirst =
            #"(?<![\d.])(\d{1,2})\.?[\s\u00A0]+(?:päivä(?:nä)?[\s\u00A0]+)?"# + names
            + #"(?:kuuta|kuussa|kuun|k\.)"# + year
        add(dayFirst) { parts, _ in
            stems.firstIndex(of: parts[2].lowercased()).flatMap { day(parts[3], String($0 + 1), parts[1]) }
        }
        let monthFirst =
            #"(?<!\p{L})"# + names + #"kuun[\s\u00A0]+(\d{1,2})\.?(?:[\s\u00A0]+päivä(?:nä)?)?"# + year
        add(monthFirst) { parts, _ in
            stems.firstIndex(of: parts[1].lowercased()).flatMap { day(parts[3], String($0 + 1), parts[2]) }
        }
        let relative = [
            ("tänään", 0), ("toissapäivänä|toissa päivänä", -2), ("ylihuomenna", 2), ("huomenna", 1),
        ]
        let yesterday = [nil, "fi"].contains(reading.language) ? [("eilen", -1)] : []
        for (words, days) in relative + yesterday {
            add(#"(?<!\p{L})(?:"# + words + #")(?!\p{L})"#) { _, today in shifted(today, days: days) }
        }
    }

    static func finnishScaled(
        _ amount: (value: ExactDecimal, end: String.Index), in text: String
    ) -> (value: ExactDecimal, end: String.Index) {
        let pattern =
            #/
            [\ \u{00A0}\u{202F}]?
            (?:(tuha(?:t|tta|nnen|nnella)) | (miljoona[an]?|milj\.?) | (miljardi[an]?|mrd\.?)) (?!\p{L})
            /#.ignoresCase()
        guard let match = text[amount.end...].prefixMatch(of: pattern) else { return amount }
        let factor: Decimal = match.1 != nil ? 1_000 : match.2 != nil ? 1_000_000 : 1_000_000_000
        guard let value = ExactDecimal(exactly: "\(amount.value.decimalValue * factor)") else { return amount }
        return (value, match.range.upperBound)
    }
}
