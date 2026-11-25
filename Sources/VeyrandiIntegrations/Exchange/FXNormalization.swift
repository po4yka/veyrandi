import Foundation
import VeyrandiApplication
import VeyrandiCore

struct FXNormalization {
    let source: FXSource
    let query: FXQuery
    let retrievedAt: Date
    let requestedDate: FinancialDate?

    init(source: FXSource, query: FXQuery, retrievedAt: Date, requestedDate: FinancialDate? = nil) {
        self.source = source; self.query = query; self.retrievedAt = retrievedAt; self.requestedDate = requestedDate
    }

    func row(
        _ quote: FXQuote, date: FinancialDate, kind: FXRateKind,
        provider: String? = nil, publication: FXPublication? = nil
    ) throws -> FXObservation {
        FXObservation(
            source: source, quote: quote,
            evidence: try FXEvidence(
                provider: provider ?? source.rawValue, referenceDate: date,
                kind: kind, publication: publication))
    }
    func quote(
        base: String, code: String, value: @autoclosure () throws -> String,
        nominal: @autoclosure () throws -> String = "1"
    ) throws -> FXQuote? {
        guard code != base else { return nil }
        guard (try? Currency(code: code)) != nil,
            (try? Currency(code: base)) != nil
        else { return nil }
        return try FXQuote(
            base: base, quote: code,
            value: FXNumeric.decimal(try value(), decimalComma: source == .cbr),
            nominal: FXNumeric.decimal(try nominal(), decimalComma: source == .cbr))
    }
    func requireNotAfterRequestedDay(_ date: FinancialDate) throws {
        if let requestedDate, date > requestedDate { throw FXError.invalidResponse }
    }
    func table(_ rows: [FXObservation], next: Date? = nil, unmapped: [FXUnmappedCurrency] = []) throws -> FXTable {
        try FXTable(
            source: source, observations: Array(Set(rows)).sorted(by: Self.precedes), retrievedAt: retrievedAt,
            nextUpdateAt: next, unmapped: unmapped.sorted(by: Self.precedes))
    }
    private static func precedes(_ lhs: FXObservation, _ rhs: FXObservation) -> Bool {
        let (left, right) = (lhs.evidence, rhs.evidence)
        return firstDifference([
            { ordered(left.referenceDate, right.referenceDate) },
            { ordered(lhs.quote.base, rhs.quote.base) },
            { ordered(lhs.quote.quote, rhs.quote.quote) },
            { ordered(left.kind.rawValue, right.kind.rawValue) },
            { ordered(left.provider, right.provider) },
            { ordered(lhs.quote.value, rhs.quote.value) },
            { ordered(lhs.quote.nominal, rhs.quote.nominal) },
            {
                ordered(
                    left.publication?.instant?.timeIntervalSince1970, right.publication?.instant?.timeIntervalSince1970)
            },
            { ordered(left.publication?.rawDate, right.publication?.rawDate) },
            { ordered(left.publication?.dateRole.rawValue, right.publication?.dateRole.rawValue) },
            { ordered(contributorKey(left), contributorKey(right)) },
        ])
    }
    private static func precedes(_ lhs: FXUnmappedCurrency, _ rhs: FXUnmappedCurrency) -> Bool {
        firstDifference([
            { ordered(lhs.identifier, rhs.identifier) },
            { ordered(lhs.date, rhs.date) },
            { ordered(lhs.value, rhs.value) },
            { ordered(lhs.reason, rhs.reason) },
        ])
    }
    private static func contributorKey(_ evidence: FXEvidence) -> String {
        evidence.contributors.map {
            "\($0.provider)|\(FXDateText.string($0.date))|\($0.rate.canonicalString)|\($0.excluded)"
        }
        .joined(separator: ";")
    }
    private static func ordered<T: Comparable>(_ lhs: T?, _ rhs: T?) -> Bool? {
        switch (lhs, rhs) {
        case (nil, nil): return nil
        case (nil, _): return true
        case (_, nil): return false
        case (let left?, let right?): return left == right ? nil : left < right
        }
    }
    private static func firstDifference(_ comparisons: [() -> Bool?]) -> Bool {
        for comparison in comparisons { if let result = comparison() { return result } }
        return false
    }
    private static let earliestInstant: Double = 631_152_000
    func stamp(_ value: FXJSON) throws -> Date {
        let text = try value.text
        guard text.range(of: #"^[0-9]+(\.[0-9]+)?\z"#, options: .regularExpression) != nil,
            let seconds = Double(text), (Self.earliestInstant...253_402_300_799).contains(seconds)
        else { throw FXError.invalidResponse }
        return Date(timeIntervalSince1970: seconds)
    }
}
