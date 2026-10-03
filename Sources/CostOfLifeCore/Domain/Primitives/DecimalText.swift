import Foundation

enum DecimalText {
    static func normalize(_ string: String) throws -> String {
        let negative = string.first == "-"
        let unsigned = negative ? String(string.dropFirst()) : string
        let parts = unsigned.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count), parts.allSatisfy({ !$0.isEmpty }),
            parts.allSatisfy({ $0.utf8.allSatisfy { (48...57).contains($0) } })
        else { throw DomainValidationError.invalidValue("decimal") }
        let wholeDigits = parts[0].drop(while: { $0 == "0" })
        let whole = wholeDigits.isEmpty ? "0" : String(wholeDigits)
        let fraction = parts.count == 2 ? String(parts[1].reversed().drop(while: { $0 == "0" }).reversed()) : ""
        let magnitude = fraction.isEmpty ? whole : whole + "." + fraction
        return negative && magnitude != "0" ? "-" + magnitude : magnitude
    }

    static func string(_ value: Decimal) -> String {
        var copy = value
        return NSDecimalString(&copy, Locale(identifier: "en_US_POSIX"))
    }
}
