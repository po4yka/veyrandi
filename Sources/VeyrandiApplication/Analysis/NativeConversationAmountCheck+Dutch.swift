extension NativeConversationAmountCheck {
    static let dutchWords = NativeAmountWords(
        exact: ["gulden", "guldens", "centen", "pond", "ponden", "tientje", "tientjes"],
        parts: [
            "honderd", "duizend", "miljoen", "miljard", "entwintig", "ëntwintig", "endertig", "ëndertig",
            "enveertig", "ënveertig", "envijftig", "ënvijftig", "enzestig", "ënzestig", "enzeventig", "ënzeventig",
            "entachtig", "ëntachtig", "ennegentig", "ënnegentig",
        ],
        starts: ["dozijn", "tiental"],
        numbers: [
            "nul", "twee", "drie", "vier", "vijf", "zes", "zeven", "acht", "negen", "tien", "elf", "twaalf",
            "dertien", "veertien", "vijftien", "zestien", "zeventien", "achttien", "negentien", "twintig", "dertig",
            "veertig", "vijftig", "zestig", "zeventig", "tachtig", "negentig", "anderhalf", "anderhalve",
        ],
        counted: [
            "dag": .day, "dagen": .day, "week": .week, "weken": .week, "maand": .month, "maanden": .month,
            "jaar": .year, "jaren": .year, "uur": .hour, "uren": .hour, "transactie": .record,
            "transacties": .record, "keer": .record, "betaling": .record, "betalingen": .record,
            "uitgave": .record, "uitgaven": .record,
            "aankoop": .record, "aankopen": .record, "categorie": .category,
            "categorieën": .category, "rekening": .account, "rekeningen": .account, "abonnementen": .subscription,
            "budgetten": .budget, "plannen": .plan,
        ])
}
