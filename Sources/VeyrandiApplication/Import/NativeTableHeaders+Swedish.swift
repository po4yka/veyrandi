import VeyrandiCore

extension NativeTableHeaders {
    static let swedishWords: [NativeImportTarget: [String]] = [
        .accountType: ["kontoslag"],
        .date: [
            "bokföringsdag", "bokföringsdatum", "transaktionsdag", "transaktionsdatum", "valutadag", "bokfört",
            "bokförd",
        ],
        .amount: ["belopp", "uttag", "insättning", "insättningar"],
        .account: ["kontonummer", "kontonamn"],
        .group: ["kategorigrupp"],
        .payee: ["mottagare", "namn", "avsändare/mottagare", "motpart", "butik"],
        .repeat: ["upprepning", "frekvens"],
        .note: ["text", "rubrik", "meddelande", "beskrivning", "specifikation", "referens"],
    ]
    static let swedishSpending = ["uttag"]
    static let swedishReceived = ["insättning", "insättningar"]
}

extension NativeImportAccountTypes {
    static let swedishWords: [AccountType: [String]] = [
        .bank: ["bankkonto", "lönekonto", "privatkonto", "transaktionskonto", "betalkonto"],
        .cash: ["kontanter", "plånbok", "kontantkassa"],
        .savings: ["sparkonto", "sparande", "buffertkonto"],
        .deposit: ["fasträntekonto", "bunden inlåning"],
        .credit: ["kreditkort", "lån", "bolån"],
        .investment: ["depå", "aktiedepå", "investeringssparkonto", "isk", "fonder", "värdepapper"],
    ]
}

extension NativeImportRepeat {
    static let swedishWords: [Self: [String]] = [
        .daily: ["varje dag", "dagligen"],
        .weekly: ["varje vecka", "veckovis"],
        .monthly: ["varje månad", "månadsvis", "månatligen"],
        .quarterly: ["varje kvartal", "kvartalsvis"],
        .yearly: ["varje år", "årligen", "årsvis"],
    ]
}
