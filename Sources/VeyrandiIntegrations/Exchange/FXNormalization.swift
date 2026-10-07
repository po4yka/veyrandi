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
    /// Checks the registry before it reads the value, so a null, object or bad number for a code that is dropped
    /// anyway never fails the table. A bad value for a registered code still fails it.
    func quote(
        base: String, code: String, value: @autoclosure () throws -> String,
        nominal: @autoclosure () throws -> String = "1"
    ) throws -> FXQuote? {
        guard code != base else { return nil }
        guard (try? Currency(code: code)) != nil,
            (try? Currency(code: base)) != nil
        else { return nil }
        return try FXQuote(
            base: base, quote: code, value: FXNumeric.decimal(try value()), nominal: FXNumeric.decimal(try nominal()))
    }
    /// A dated read may get an earlier publication, because the provider returns its latest one before the day. A
    /// publication from after the day is a wrong answer and is never filtered into an empty table.
    func requireNotAfterRequestedDay(_ date: FinancialDate) throws {
        if let requestedDate, date > requestedDate { throw FXError.invalidResponse }
    }
    func table(_ rows: [FXObservation], next: Date? = nil, unmapped: [FXUnmappedCurrency] = []) throws -> FXTable {
        let ordered = Array(Set(rows)).sorted {
            if $0.evidence.referenceDate != $1.evidence.referenceDate {
                return $0.evidence.referenceDate < $1.evidence.referenceDate
            }
            return ($0.quote.base + $0.quote.quote + $0.evidence.kind.rawValue)
                < ($1.quote.base + $1.quote.quote + $1.evidence.kind.rawValue)
        }
        return try FXTable(
            source: source, observations: ordered, retrievedAt: retrievedAt,
            nextUpdateAt: next, unmapped: unmapped)
    }
    func stamp(_ value: FXJSON) throws -> Date {
        guard let seconds = Double(try value.text), seconds.isFinite, (0...253_402_300_799).contains(seconds) else {
            throw FXError.invalidResponse
        }
        return Date(timeIntervalSince1970: seconds)
    }
}
