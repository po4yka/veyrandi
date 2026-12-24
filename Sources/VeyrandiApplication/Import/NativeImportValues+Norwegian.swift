import Foundation
import VeyrandiCore

extension NativeImportValues {
    static func norwegianAmount(_ text: String) -> String {
        text.replacing(#/(?i)^([\s(+\-−]*)(?:NOK|kr\.?)(?![a-z])\s*/#) { $0.output.1 }
            .replacing(#/(?i)([^a-z\s])\s*(?:NOK|kr\.?|kroner)(?=\s*[)\-]?\s*$)/#) { $0.output.1 }
            .replacing(#/,[-–—]+(?=\s*\)?\s*$)/#, with: "")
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
