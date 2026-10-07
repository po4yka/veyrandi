import Foundation
import Testing

@testable import VeyrandiCore

struct FXAcceptedBasisTests {
    static var day: FinancialDate { get throws { try FinancialDate(year: 2026, month: 10, day: 3) } }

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
            table: table, from: "GEL", to: "USD", asOf: (try Self.day), kind: .officialReference)
        let pair = CurrencyPair(source: .gel, destination: .usd)
        #expect(throws: DomainValidationError.precisionLoss) {
            try conversion.acceptedBasis(pair: pair, quantization: DecimalQuantization(scale: 2, rounding: .halfEven))
        }
        let basis = try conversion.acceptedBasis(
            pair: pair, quantization: DecimalQuantization(scale: 6, rounding: .halfEven))
        #expect(basis.basis.rate == (try ExactDecimal("0.000333")))
        #expect(try conversion.applying(to: Money("3000", currency: .gel), destination: .usd).value == .one)
    }

    @Test func provenanceNamesTheKindAndEveryLegProvider() throws {
        let instant = Date(timeIntervalSince1970: 1_790_000_000)
        let published = try FXPublication(instant: instant)
        let nbg = try Self.table([
            Self.observation("USD", "2.6", publication: published), Self.observation("EUR", "3"),
        ])
        let direct = try FXConversion.resolve(
            table: nbg, from: "USD", to: "GEL", asOf: (try Self.day), kind: .officialReference)
        let pivot = try FXConversion.resolve(
            table: nbg, from: "USD", to: "EUR", asOf: (try Self.day), kind: .officialReference)
        let tbc = try Self.table(
            [
                Self.observation("USD", "2.6", source: .tbc, provider: "TBC", kind: .bankBuy),
                Self.observation("USD", "2.7", source: .tbc, provider: "TBC", kind: .bankSell),
                Self.observation("EUR", "2.86", source: .tbc, provider: "TBC", kind: .bankBuy),
                Self.observation("EUR", "2.97", source: .tbc, provider: "TBC", kind: .bankSell),
            ], source: .tbc)
        let bankCross = try FXConversion.bankResolve(table: tbc, from: "EUR", to: "USD", asOf: (try Self.day))
        let quantization = try DecimalQuantization(scale: 6, rounding: .halfEven)

        let official = try direct.acceptedBasis(
            pair: CurrencyPair(source: .usd, destination: .gel), quantization: quantization)
        let pivoted = try pivot.acceptedBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), quantization: quantization)
        let crossed = try bankCross.acceptedBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), quantization: quantization)

        #expect(official.basis.provenance.source == "nbg:officialReference/NBG")
        #expect(pivoted.basis.provenance.source == "nbg:officialReference/NBG+officialReference/NBG")
        #expect(crossed.basis.provenance.source == "tbc:bankBuy/TBC+bankSell/TBC")
        #expect(official.basis.provenance.observedAt == instant)
        #expect(pivoted.basis.provenance.observedAt == instant)
        #expect(crossed.basis.provenance.observedAt == nil)
    }

    @Test func preferredSourceMatchesTheSourceOfAnAcceptedBasis() throws {
        let nbg = try Self.table([Self.observation("USD", "2.6")])
        let conversion = try FXConversion.resolve(
            table: nbg, from: "USD", to: "GEL", asOf: (try Self.day), kind: .officialReference)
        let pair = CurrencyPair(source: .usd, destination: .gel)
        let accepted = try conversion.acceptedBasis(
            pair: pair, quantization: DecimalQuantization(scale: 6, rounding: .halfEven))
        let manual = try ExchangeRateBasis.manual(pair: pair, rate: "2.5", date: (try Self.day))

        func selected(_ preferred: String) throws -> ExchangeRateBasis? {
            try ExchangeSelection.select(
                pair: pair, asOf: (try Self.day), rates: [accepted.basis, manual],
                policy: ExchangeSelectionPolicy(preferredSource: preferred, preferManual: false)
            )?.observation
        }
        #expect(try selected("nbg") == accepted.basis)
        #expect(try selected(accepted.basis.provenance.source) == accepted.basis)
        #expect(try selected("cbr") == nil)
        #expect(try selected("nbg:officialReference/OTHER") == nil)
        #expect(try selected("Manual") == manual)
    }

    @Test func aCallerSuppliedIdentifierMakesRepeatedBasesEqual() throws {
        let nbg = try Self.table([Self.observation("USD", "2.6")])
        let conversion = try FXConversion.resolve(
            table: nbg, from: "USD", to: "GEL", asOf: (try Self.day), kind: .officialReference)
        let pair = CurrencyPair(source: .usd, destination: .gel)
        let quantization = try DecimalQuantization(scale: 6, rounding: .halfEven)
        let first = try conversion.acceptedBasis(pair: pair, quantization: quantization)
        let second = try conversion.acceptedBasis(pair: pair, quantization: quantization)
        #expect(first.basis != second.basis)

        let id = EntityID<ExchangeRateBasis>()
        let fixedFirst = try conversion.acceptedBasis(pair: pair, quantization: quantization, id: id)
        let fixedSecond = try conversion.acceptedBasis(pair: pair, quantization: quantization, id: id)
        #expect(fixedFirst.basis.id == id)
        #expect(fixedFirst.basis == fixedSecond.basis)

        let manual = try ExchangeRateBasis.manual(pair: pair, rate: "2.5", date: (try Self.day), id: id)
        let manualDecimal = try ExchangeRateBasis.manual(
            pair: pair, rate: ExactDecimal("2.5"), date: (try Self.day), id: id)
        #expect(manual.id == id)
        #expect(manual == manualDecimal)
        #expect(
            try ExchangeRateBasis.manual(pair: pair, rate: "2.5", date: (try Self.day))
                != ExchangeRateBasis.manual(pair: pair, rate: "2.5", date: (try Self.day)))
    }
}
