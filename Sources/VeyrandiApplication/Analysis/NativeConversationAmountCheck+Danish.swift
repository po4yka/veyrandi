extension NativeConversationAmountCheck {
    static let danishWords = NativeAmountWords(
        exact: ["kr", "krone", "kroner", "øre", "tkr", "mio", "mia"],
        parts: [
            "hundrede", "tusind", "million", "milliard", "ogtyve", "ogtredive", "ogfyrre", "oghalvtreds", "ogtres",
            "oghalvfjerds", "ogfirs", "oghalvfems",
        ],
        numbers: [
            "nul", "tre", "fire", "fem", "seks", "syv", "otte", "elleve", "tolv", "tretten", "fjorten", "femten",
            "seksten", "sytten", "atten", "nitten", "tyve", "tredive", "fyrre", "halvtreds", "tres", "halvfjerds",
            "firs", "halvfems", "halvanden", "halvandet",
        ],
        counted: [
            "dag": .day, "dage": .day, "uge": .week, "uger": .week, "måned": .month, "måneder": .month,
            "år": .year, "time": .hour, "timer": .hour, "postering": .record, "posteringer": .record,
            "gang": .record, "gange": .record, "betaling": .record, "betalinger": .record, "udgift": .record,
            "udgifter": .record, "køb": .record, "kategori": .category, "kategorier": .category,
            "konto": .account, "konti": .account, "abonnement": .subscription, "abonnementer": .subscription,
            "budgetter": .budget, "planer": .plan,
        ])
}
