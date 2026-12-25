import Foundation

extension NativeTableHeaders {
    static let norwegianWords: [NativeImportTarget: [String]] = [
        .accountType: ["kontotype"],
        .date: [
            "dato", "betalingsdato", "bokføringsdato", "bokført dato", "bokført", "rentedato", "transaksjonsdato",
            "utført dato",
        ],
        .amount: [
            "beløp", "beløp ut", "beløp inn", "ut av konto", "ut fra konto", "inn på konto", "ut", "inn", "uttak",
            "innskudd",
        ],
        .account: ["kontonavn", "kontonummer", "fra konto"],
        .group: ["hovedkategori"],
        .category: ["underkategori"],
        .payee: ["mottaker", "mottakernavn", "betaler", "navn", "motpart", "butikk"],
        .repeat: ["gjentakelse", "frekvens"],
        .note: ["forklaring", "beskrivelse", "melding", "merknad", "tekst", "notat"],
    ]

    static let norwegianSpending = [
        "ut av konto", "ut fra konto", "ut", "beløp ut", "uttak",
    ].map(NativeImportValues.key)
    static let norwegianReceived = ["inn på konto", "inn", "beløp inn", "innskudd"].map(NativeImportValues.key)
}
