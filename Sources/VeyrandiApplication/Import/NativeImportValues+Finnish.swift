import VeyrandiCore

extension NativeTableHeaders {
    static let finnishWords: [NativeImportTarget: [String]] = [
        .accountType: ["tilityyppi", "tilin tyyppi"],
        .date: ["päivämäärä", "päivä", "pvm", "kirjauspäivä", "arvopäivä", "maksupäivä", "tapahtumapäivä"],
        .amount: ["määrä", "määrä euroa", "summa", "rahamäärä"],
        .currency: ["valuutta"],
        .account: ["tili", "tilinumero", "tilin nimi"],
        .group: ["ryhmä", "kategoriaryhmä", "luokkaryhmä"],
        .category: ["kategoria", "luokka"],
        .payee: [
            "saaja/maksaja", "saaja / maksaja", "saajan nimi", "saaja", "maksunsaaja", "maksaja", "nimi", "kauppias",
        ],
        .repeat: ["toisto", "toistuvuus"],
        .note: ["viesti", "selite", "selitys", "kuvaus", "otsikko", "muistiinpano", "lisätiedot"],
    ]
}

extension NativeImportAccountTypes {
    static let finnishWords: [AccountType: [String]] = [
        .bank: ["pankkitili", "käyttötili", "pankki"],
        .cash: ["käteinen", "käteisvarat", "lompakko"],
        .savings: ["säästötili", "säästöt"],
        .deposit: ["määräaikaistalletus", "määräaikaistili", "talletus"],
        .credit: ["luottokortti", "luotto", "luottotili", "laina"],
        .investment: ["sijoitustili", "arvo-osuustili", "osakesäästötili", "sijoitukset"],
    ]
}

extension NativeImportRepeat {
    static let finnishWords: [Self: [String]] = [
        .daily: ["päivittäin", "joka päivä"],
        .weekly: ["viikoittain", "joka viikko"],
        .monthly: ["kuukausittain", "joka kuukausi"],
        .quarterly: ["neljännesvuosittain", "joka vuosineljännes"],
        .yearly: ["vuosittain", "joka vuosi"],
    ]
}
