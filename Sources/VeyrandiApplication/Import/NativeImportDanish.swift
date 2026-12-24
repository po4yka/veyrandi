import Foundation
import VeyrandiCore

extension NativeImportValues {
    static let kroneMark = #"(?i)(?<!\p{L})(?:kr|dkk)(?!\p{L})"#

    static func danishAmount(_ text: String) -> String {
        text.replacingOccurrences(
            of: #"(?i)^\s*(?:kr\.?|dkk)(?!\p{L})\s*|\s*(?<!\p{L})(?:kr\.?|dkk)(?=\s*[)\-]?\s*$)"#, with: "",
            options: .regularExpression)
    }

    static func danishDate(_ text: String) -> String? {
        guard let match = text.wholeMatch(of: #/(\d{1,2})/(\d{1,2})-(\d{4})/#) else { return nil }
        return "\(match.3)-\(match.2)-\(match.1)"
    }
}

extension NativeTableHeaders {
    static let danishWords: [NativeImportTarget: [String]] = [
        .accountType: ["kontotype"],
        .date: [
            "dato", "bogføringsdato", "bogført", "bogført dato", "transaktionsdato", "posteringsdato", "rentedato",
            "valørdato",
        ],
        .amount: ["beløb", "beløb i dkk", "transaktionsbeløb", "hævet"],
        .account: ["kontonavn", "kontonummer"],
        .group: ["hovedkategori", "kategorigruppe"],
        .category: ["underkategori"],
        .payee: ["modtager", "modtagers navn", "navn", "modpart", "butik", "betalingsmodtager"],
        .repeat: ["gentagelse", "gentages", "frekvens"],
        .note: ["tekst", "beskrivelse", "posteringstekst", "bemærkning", "besked", "kommentar", "meddelelse"],
    ]
    static let danishWithdrawn = ["hævet", "udbetalt", "ud"]
    static let danishReceived = ["indsat", "indbetalt", "ind"]
}

extension NativeImportRepeat {
    static let danishWords: [Self: [String]] = [
        .daily: ["dagligt", "daglig", "hver dag"],
        .weekly: ["ugentligt", "ugentlig", "hver uge"],
        .monthly: ["månedligt", "månedlig", "hver måned", "månedsvis"],
        .quarterly: ["kvartalsvis", "hvert kvartal"],
        .yearly: ["årligt", "årlig", "hvert år"],
    ]
}

extension NativeImportAccountTypes {
    static let danishWords: [AccountType: [String]] = [
        .bank: ["lønkonto", "budgetkonto", "nemkonto"],
        .cash: ["kontanter", "pung", "tegnebog"],
        .savings: ["opsparing", "opsparingskonto"],
        .deposit: ["aftaleindskud", "tidsindskud", "bindingskonto"],
        .credit: ["kreditkort"],
        .investment: ["investering", "aktiedepot", "værdipapirdepot", "aktiesparekonto"],
    ]
}
