extension NativeConversationAmountCheck {
    static let norwegianWords = NativeAmountWords(
        exact: ["kr", "krone", "kroner", "øre"],
        parts: [
            "hundre", "tusen", "million", "milliard", "ogtyve", "ogtredve", "ogførti", "ogfemti", "ogseksti",
            "ogsytti", "ogåtti", "ognitti",
        ],
        numbers: [
            "null", "tre", "fire", "fem", "seks", "sju", "syv", "åtte", "elleve", "tolv", "tretten", "fjorten",
            "femten", "seksten", "sytten", "atten", "nitten", "tyve", "tredve", "halvannen", "halvannet", "dusin",
        ],
        numberStarts: ["tjue", "tretti", "førti", "femti", "seksti", "sytti", "åtti", "nitti"],
        counted: [
            "dag": .day, "dager": .day, "uke": .week, "uker": .week, "måned": .month, "måneder": .month,
            "år": .year, "timer": .hour, "transaksjon": .record, "transaksjoner": .record,
            "betaling": .record, "betalinger": .record, "utgift": .record, "utgifter": .record, "kjøp": .record,
            "gang": .record, "ganger": .record, "kategori": .category, "kategorier": .category, "konto": .account,
            "kontoer": .account, "abonnement": .subscription, "abonnementer": .subscription, "budsjett": .budget,
            "budsjetter": .budget, "plan": .plan, "planer": .plan,
        ])

    static let norwegianMonths: Set<String> = [
        "januar", "februar", "mars", "mai", "juni", "juli", "oktober", "desember",
    ]
}
