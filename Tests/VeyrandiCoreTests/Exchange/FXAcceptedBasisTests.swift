import Foundation
import Testing

@testable import VeyrandiCore

struct FXAcceptedBasisTests {
    static let day = try! FinancialDate(year: 2026, month: 10, day: 3)

    static func observation(
        _ code: String, _ value: String, source: FXSource = .nbg, provider: String = "NBG",
        kind: FXRateKind = .officialReference, nominal: String = "1", publication: FXPublication? = nil
    ) throws -> FXObservation {
        FXObservation(
            source: source,
            quote: try FXQuote(base: code, quote: "GEL", value: ExactDecimal(value), nominal: ExactDecimal(nominal)),
            evidence: try FXEvidence(
                provider: provider, referenceDate: day, kind: kind, publication: publication))
    }

    static func table(_ rows: [FXObservation], source: FXSource = .nbg) throws -> FXTable {
        try FXTable(source: source, observations: rows, retrievedAt: Date(timeIntervalSince1970: 0))
    }

    @Test func tinyRateThatQuantizesToZeroIsAPrecisionLoss() throws {
        let table = try Self.table([Self.observation("USD", "3000")])
        let conversion = try FXConversion.resolve(
            table: table, from: "GEL", to: "USD", asOf: Self.day, kind: .officialReference)
        let pair = CurrencyPair(source: .gel, destination: .usd)
        #expect(throws: DomainValidationError.precisionLoss) {
            try conversion.acceptedBasis(pair: pair, quantization: DecimalQuantization(scale: 2, rounding: .halfEven))
        }
        let basis = try conversion.acceptedBasis(
            pair: pair, quantization: DecimalQuantization(scale: 6, rounding: .halfEven))
        #expect(basis.basis.rate == (try ExactDecimal("0.000333")))
        #expect(try conversion.applying(to: Money("3000", currency: .gel), destination: .usd).value == .one)
    }
}
