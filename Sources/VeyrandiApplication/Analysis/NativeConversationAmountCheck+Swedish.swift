import Foundation
import VeyrandiCore

extension NativeConversationAmountCheck {
    static let swedishWords = NativeAmountWords(
        exact: [
            "kr", "krona", "kronor", "kronan", "kronorna", "öre", "spänn", "tkr", "mkr", "mnkr", "mdkr", "ksek", "msek",
            "euron", "dollarn", "pund",
        ],
        parts: ["hundra", "tusen", "miljon", "miljard"],
        starts: ["dussin", "halvannan"],
        numbers: [
            "noll", "två", "tre", "fyra", "fem", "sex", "sju", "åtta", "nio", "tio", "elva", "tolv", "tretton",
            "fjorton", "femton", "sexton", "sjutton", "arton", "nitton",
        ],
        numberStarts: ["tjugo", "trettio", "fyrtio", "femtio", "sextio", "sjuttio", "åttio", "nittio"],
        counted: [
            "dag": .day, "dagar": .day, "vecka": .week, "veckor": .week, "månad": .month, "månader": .month,
            "år": .year, "timme": .hour, "timmar": .hour, "transaktion": .record, "transaktioner": .record,
            "gång": .record, "gånger": .record, "betalning": .record, "betalningar": .record, "utgift": .record,
            "utgifter": .record, "köp": .record, "kategori": .category, "kategorier": .category, "konto": .account,
            "konton": .account, "prenumeration": .subscription, "prenumerationer": .subscription,
            "budget": .budget, "budgetar": .budget, "plan": .plan, "planer": .plan, "dagarna": .day,
            "veckorna": .week, "månaderna": .month, "åren": .year, "timmarna": .hour, "transaktionerna": .record,
            "gångerna": .record, "betalningarna": .record, "utgifterna": .record, "inköp": .record,
            "köpen": .record, "kategorierna": .category, "kontona": .account, "abonnemang": .subscription,
            "prenumerationerna": .subscription, "budgetarna": .budget, "planerna": .plan,
        ])

    static func isSwedishYearLead(_ before: Substring) -> Bool {
        let lead = before.reversed().drop { $0 == " " || $0 == "," || $0.isNumber }.prefix(while: \.isLetter)
        return ["sedan", "under", "år"].contains(String(lead.reversed()).caseKey)
    }
}
