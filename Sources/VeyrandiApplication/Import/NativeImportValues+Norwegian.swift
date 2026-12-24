import Foundation
import VeyrandiCore

extension NativeImportValues {
    static func kroneAmount(_ text: String) -> String {
        text.replacing(#/(?i)^([\s(+\-−]*)(?:NOK|SEK|DKK|kr\.?)(?!\p{L})\s*/#) { $0.output.1 }
            .replacing(#/(?i)([^\p{L}\s])\s*(?:NOK|SEK|DKK|kroner|kronor|kr\.?)(?=\s*[)\-]?\s*$)/#) { $0.output.1 }
            .replacing(#/,[-–—]+(?=\s*\)?\s*$)/#, with: "")
    }

    static func kroneFits(_ text: String, currency: Currency) -> Bool? {
        guard let match = text.firstMatch(of: #/(?i)(NOK|SEK|DKK|kroner|kronor|kr)(?!\p{L})/#) else { return nil }
        if let previous = text[..<match.range.lowerBound].last, previous.isLetter { return nil }
        let mark = match.1.uppercased()
        return mark.hasPrefix("KR") ? NativeCaptureParser.kroneHomes.contains(currency.code) : currency.code == mark
    }
}

extension NativeImportAccountTypes {
    static let norwegianWords: [AccountType: [String]] = [
        .bank: ["brukskonto", "bankkonto", "lønnskonto", "regningskonto"],
        .cash: ["kontanter", "lommebok"],
        .savings: ["sparekonto", "sparing", "bsu"],
        .deposit: ["fastrentekonto"],
        .credit: ["kredittkort", "kreditt", "kredittkonto", "lån"],
        .investment: ["aksjesparekonto", "investeringskonto", "fondskonto"],
    ]
}

extension NativeImportRepeat {
    static let norwegianWords: [Self: [String]] = [
        .daily: ["daglig", "hver dag"],
        .weekly: ["ukentlig", "hver uke"],
        .monthly: ["månedlig", "hver måned"],
        .quarterly: ["kvartalsvis", "hvert kvartal"],
        .yearly: ["årlig", "hvert år"],
    ]
}
