import CostOfLifeApplication
import CostOfLifeCore
import Foundation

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
    func quote(base: String, code: String, value: String, nominal: String = "1") throws -> FXQuote? {
        guard code != base else { return nil }
        guard (try? Currency(code: code, minorUnits: 0)) != nil,
            (try? Currency(code: base, minorUnits: 0)) != nil
        else { return nil }
        return try FXQuote(
            base: base, quote: code, value: FXNumeric.decimal(value), nominal: FXNumeric.decimal(nominal))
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
