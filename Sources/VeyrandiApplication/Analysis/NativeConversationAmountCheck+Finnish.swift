extension NativeConversationAmountCheck {
    static let finnishWords = NativeAmountWords(
        exact: [
            "euroa", "euron", "eurot", "euroja", "eurolla", "euroon", "eurosta", "eurossa", "eurolle",
            "sentti", "senttiä", "sentit", "snt", "kruunu", "kruunua", "kruunun", "kruunuissa",
            "dollari", "dollaria", "dollarin", "dollarit", "dollareita", "puntaa", "punnan", "punnat",
            "rupla", "ruplaa", "ruplan", "jeni", "jeniä", "frangin", "frangit", "milj", "mrd",
            "satoja", "satasen", "satanen", "satasta", "tusina", "tusinan", "tusinaa",
        ],
        parts: [
            "tuhat", "tuhanne", "tuhante", "tuhans", "miljoon", "miljard", "kymmen", "seitsem", "kahdeksa", "yhdeksä",
        ],
        numbers: [
            "nolla", "nollan",
            "kaksi", "kahden", "kahta", "kahdessa", "kahdesta", "kahteen", "kahdella", "kahdelle",
            "kolme", "kolmen", "kolmea", "kolmessa", "kolmesta", "kolmeen", "kolmella", "kolmelle",
            "neljä", "neljän", "neljää", "neljässä", "neljästä", "neljään", "neljällä", "neljälle",
            "viisi", "viiden", "viittä", "viidessä", "viidestä", "viiteen", "viidellä", "viidelle",
            "kuusi", "kuuden", "kuutta", "kuudessa", "kuudesta", "kuuteen", "kuudella", "kuudelle",
            "sata", "sadan", "sataa", "sadassa", "sadasta", "sataan", "sadalla", "sadalle",
            "puolitoista", "puolentoista", "puoltatoista",
        ],
        counted: [
            "päivä": .day, "päivää": .day, "päivän": .day, "päivässä": .day, "viikko": .week, "viikkoa": .week,
            "viikon": .week, "viikossa": .week, "kuukausi": .month, "kuukautta": .month, "kuukauden": .month,
            "kuukaudessa": .month, "vuosi": .year, "vuotta": .year, "vuoden": .year, "vuodessa": .year,
            "tunti": .hour, "tuntia": .hour, "tunnissa": .hour, "tapahtuma": .record, "tapahtumaa": .record,
            "tapahtumassa": .record, "maksu": .record, "maksua": .record, "maksussa": .record, "ostos": .record,
            "ostosta": .record, "kerta": .record, "kertaa": .record, "kategoria": .category,
            "kategoriaa": .category, "kategoriassa": .category, "tili": .account, "tiliä": .account,
            "tilillä": .account, "tilaus": .subscription, "tilausta": .subscription,
            "tilauksessa": .subscription, "budjetti": .budget, "budjettia": .budget, "budjetissa": .budget,
            "suunnitelma": .plan, "suunnitelmaa": .plan, "suunnitelmassa": .plan,
        ])

    static let finnishMonths = Set(
        ["tammi", "helmi", "maalis", "huhti", "touko", "kesä", "heinä", "elo", "syys", "loka", "marras", "joulu"]
            .flatMap { stem in ["kuu", "kuuta", "kuun", "kuussa"].map { stem + $0 } })
    static let finnishYearLeads = finnishMonths.union(["vuonna", "vuoden", "vuodesta", "vuoteen", "vuodelta"])

    static var finnishCompound: Regex<Substring> {
        #/
        (?:yks|yhd|yht|kaks|kahd|kaht|kolm|neljä|viis|viid|viit|kuus|kuud|kuut|pari|puoli|puol)
        \p{L}*(?:toist|sata(?!m)|sada|satoj)\p{L}*
        /#
    }
}
