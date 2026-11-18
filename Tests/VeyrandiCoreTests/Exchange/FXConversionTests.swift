import Foundation
import Testing
@testable import VeyrandiCore

struct FXConversionTests {
    @Test func nominalCrossRate() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let usd = FXObservation(
            source: .nbg,
            quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal("2.60")),
            evidence: try FXEvidence(provider: "NBG", referenceDate: day, kind: .officialReference))
        let rub = FXObservation(
            source: .nbg,
            quote: try FXQuote(base: "RUB", quote: "GEL", value: ExactDecimal("3.12"), nominal: ExactDecimal("100")),
            evidence: try FXEvidence(provider: "NBG", referenceDate: day, kind: .officialReference))
        let table = try FXTable(source: .nbg, observations: [usd, rub], retrievedAt: Date(timeIntervalSince1970: 0))
        let result = try FXConversion.resolve(table: table, from: "USD", to: "RUB", asOf: day, kind: .officialReference)
        #expect(
            result.multiplier == (try ExactRational(numerator: ExactDecimal("250"), denominator: ExactDecimal("3"))))
        #expect(result.legs.count == 2)
    }
}

extension FXConversionTests {
    private func row(_ value: String, date: FinancialDate, provider: String = "NBG") throws -> FXObservation {
        FXObservation(
            source: .nbg, quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal(value)),
            evidence: try FXEvidence(provider: provider, referenceDate: date, kind: .officialReference))
    }
    @Test func inverseIdentityAndFutureCutoff() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let table = try FXTable(
            source: .nbg, observations: [row("2.5", date: day), row("9", date: day.adding(days: 1))],
            retrievedAt: Date(timeIntervalSince1970: 0))
        let inverse = try FXConversion.resolve(
            table: table, from: "GEL", to: "USD", asOf: day, kind: .officialReference)
        #expect(inverse.multiplier == ExactRational(try ExactDecimal("0.4")))
        #expect(
            try FXConversion.resolve(
                table: table, from: "GEL", to: "GEL", asOf: day,
                kind: .officialReference
            ).multiplier == .one)
        #expect(throws: FXError.unavailable) {
            try FXConversion.resolve(table: table, from: "GEL", to: "EUR", asOf: day, kind: .officialReference)
        }
    }
    @Test func conflictsAndMixedProvidersCannotProduceCross() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let other = FXObservation(
            source: .nbg, quote: try FXQuote(base: "EUR", quote: "GEL", value: ExactDecimal("3")),
            evidence: try FXEvidence(provider: "OTHER", referenceDate: day, kind: .officialReference))
        let mixed = try FXTable(
            source: .nbg, observations: [row("2.5", date: day), other],
            retrievedAt: Date(timeIntervalSince1970: 0))
        #expect(throws: FXError.unavailable) {
            try FXConversion.resolve(table: mixed, from: "USD", to: "EUR", asOf: day, kind: .officialReference)
        }
    }
    @Test func quantizedBasisRetainsExactDerivation() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let table = try FXTable(
            source: .nbg, observations: [row("3", date: day)],
            retrievedAt: Date(timeIntervalSince1970: 0))
        let result = try FXConversion.resolve(table: table, from: "GEL", to: "USD", asOf: day, kind: .officialReference)
        let basis = try result.acceptedBasis(
            pair: CurrencyPair(source: .gel, destination: .usd),
            quantization: DecimalQuantization(scale: 6, rounding: .halfEven))
        #expect(basis.basis.rate == (try ExactDecimal("0.333333")))
        #expect(basis.quantization.wasRounded)
        #expect(basis.derivation.multiplier.canonicalDenominator == "3")
        #expect(try result.applying(to: Money("3", currency: .gel), destination: .usd).value == .one)
    }
}

extension FXConversionTests {
    @Test func bankCrossUsesBuyThenSellAndIdentityIsOne() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let inputs: [(String, String, FXRateKind)] = [
            ("USD", "2.6", .bankBuy), ("USD", "2.7", .bankSell),
            ("EUR", "2.86", .bankBuy), ("EUR", "2.97", .bankSell),
        ]
        let rows = try inputs.map { code, value, kind in
            FXObservation(
                source: .tbc, quote: try FXQuote(base: code, quote: "GEL", value: ExactDecimal(value)),
                evidence: try FXEvidence(provider: "TBC", referenceDate: day, kind: kind))
        }
        let table = try FXTable(source: .tbc, observations: rows, retrievedAt: Date(timeIntervalSince1970: 0))
        let cross = try FXConversion.bankResolve(table: table, from: "EUR", to: "USD", asOf: day)
        #expect(
            cross.multiplier == (try ExactRational(numerator: ExactDecimal("2.86"), denominator: ExactDecimal("2.7"))))
        #expect(cross.legs.map(\.evidence.kind) == [.bankBuy, .bankSell])
        let identity = try FXConversion.bankResolve(table: table, from: "USD", to: "USD", asOf: day)
        #expect(identity.multiplier == .one)
    }
}

extension FXConversionTests {
    @Test func tableRejectsConflictingPublishedQuote() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        #expect(throws: FXError.conflict) {
            try FXTable(
                source: .nbg, observations: [row("2.5", date: day), row("2.6", date: day)],
                retrievedAt: Date(timeIntervalSince1970: 0))
        }
    }
}

extension FXConversionTests {
    private static var day: FinancialDate { get throws { try FinancialDate(year: 2026, month: 10, day: 3) } }

    private func quote(
        _ base: String, _ value: String, provider: String, quote: String = "GEL", nominal: String = "1"
    ) throws -> FXObservation {
        FXObservation(
            source: .nbg,
            quote: try FXQuote(base: base, quote: quote, value: ExactDecimal(value), nominal: ExactDecimal(nominal)),
            evidence: try FXEvidence(provider: provider, referenceDate: (try Self.day), kind: .officialReference))
    }

    private func permutations<T>(_ items: [T]) -> [[T]] {
        guard let first = items.first else { return [[]] }
        let rest = permutations(Array(items.dropFirst()))
        return rest.flatMap { tail in
            (0...tail.count).map { index in Array(tail[..<index]) + [first] + Array(tail[index...]) }
        }
    }

    private func resolve(_ rows: [FXObservation], from: String, to destination: String) throws -> FXConversion {
        let table = try FXTable(source: .nbg, observations: rows, retrievedAt: Date(timeIntervalSince1970: 0))
        return try FXConversion.resolve(
            table: table, from: from, to: destination, asOf: (try Self.day), kind: .officialReference)
    }

    @Test func equalDirectPathsChooseTheSameLegWhateverTheRowOrder() throws {
        let rows = [try quote("USD", "2.5", provider: "B"), try quote("USD", "2.5", provider: "A")]
        for ordered in permutations(rows) {
            let result = try resolve(ordered, from: "USD", to: "GEL")
            #expect(result.legs.map(\.evidence.provider) == ["A"])
        }
    }

    @Test func equalPivotPathsChooseTheSameLegsWhateverTheRowOrder() throws {
        let rows = [
            try quote("USD", "2.5", provider: "B"), try quote("EUR", "5", provider: "B"),
            try quote("USD", "2.5", provider: "A"), try quote("EUR", "5", provider: "A"),
        ]
        for ordered in permutations(rows) {
            let result = try resolve(ordered, from: "USD", to: "EUR")
            #expect(result.legs.map(\.evidence.provider) == ["A", "A"])
            #expect(result.legs.map(\.quote.base) == ["USD", "EUR"])
        }
    }

    @Test func equalRatesWithDifferentNominalsChooseTheSameRow() throws {
        let rows = [
            try quote("USD", "250", provider: "A", nominal: "100"), try quote("USD", "2.5", provider: "A"),
        ]
        let chosen = try Set(permutations(rows).map { try resolve($0, from: "USD", to: "GEL").legs })
        #expect(chosen.count == 1)
    }

    @Test func rowsThatDifferOnlyInPublicationChooseTheSameEvidenceWhateverTheRowOrder() throws {
        func published(_ instant: TimeInterval?, raw: String?, role: FXDateRole = .effective) throws -> FXObservation {
            let publication = try FXPublication(
                instant: instant.map { Date(timeIntervalSince1970: $0) }, rawDate: raw, dateRole: role)
            return FXObservation(
                source: .nbg, quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal("2.5")),
                evidence: try FXEvidence(
                    provider: "A", referenceDate: Self.day, kind: .officialReference, publication: publication))
        }
        let rows = [
            try published(200, raw: "b"), try published(100, raw: "b"), try published(100, raw: "a"),
            try published(nil, raw: nil), try published(100, raw: "a", role: .reporting),
        ]
        let chosen = try Set(permutations(rows).map { try resolve($0, from: "USD", to: "GEL").legs })
        #expect(chosen.count == 1)
    }

    @Test func rowsThatDifferOnlyInContributorCountChooseTheSameEvidenceWhateverTheRowOrder() throws {
        func blended(_ contributors: Int) throws -> FXObservation {
            let inputs = try (0..<contributors).map { index in
                try FXContributor(
                    provider: "C\(index)", date: Self.day, rate: ExactDecimal("2.5"), excluded: false)
            }
            return FXObservation(
                source: .nbg, quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal("2.5")),
                evidence: try FXEvidence(
                    provider: "A", referenceDate: Self.day, kind: .officialReference, contributors: inputs))
        }
        let rows = [try blended(2), try blended(0), try blended(1)]
        let chosen = try Set(permutations(rows).map { try resolve($0, from: "USD", to: "GEL").legs })
        #expect(chosen.count == 1)
    }

    @Test func aDirectObservationWinsOverATriangulatedPath() throws {
        let rows = [
            try quote("USD", "2.5", provider: "A"), try quote("EUR", "3", provider: "A"),
            try quote("USD", "0.9", provider: "A", quote: "EUR"),
        ]
        let result = try resolve(rows, from: "USD", to: "EUR")
        #expect(result.legs.count == 1)
        #expect(result.multiplier == ExactRational(try ExactDecimal("0.9")))
        let inverse = try resolve(rows, from: "EUR", to: "USD")
        #expect(inverse.legs.count == 1)
        #expect(inverse.multiplier == (try ExactRational.one.divided(by: ExactRational(ExactDecimal("0.9")))))
    }

    @Test func conflictingDirectAndInverseObservationsStillConflict() throws {
        let rows = [
            try quote("USD", "0.9", provider: "A", quote: "EUR"), try quote("EUR", "1.2", provider: "A", quote: "USD"),
        ]
        #expect(throws: FXError.conflict) { try resolve(rows, from: "USD", to: "EUR") }
    }

    @Test func withoutADirectObservationTheTriangleIsUsed() throws {
        let rows = [try quote("USD", "2.5", provider: "A"), try quote("EUR", "3", provider: "A")]
        let result = try resolve(rows, from: "USD", to: "EUR")
        #expect(result.legs.count == 2)
        #expect(
            result.multiplier == (try ExactRational(numerator: ExactDecimal("2.5"), denominator: ExactDecimal("3"))))
    }

    private func bankTable() throws -> FXTable {
        let rows = try [("2.6", FXRateKind.bankBuy), ("2.7", .bankSell)].map { value, kind in
            FXObservation(
                source: .tbc, quote: try FXQuote(base: "USD", quote: "GEL", value: ExactDecimal(value)),
                evidence: try FXEvidence(provider: "TBC", referenceDate: (try Self.day), kind: kind))
        }
        return try FXTable(source: .tbc, observations: rows, retrievedAt: Date(timeIntervalSince1970: 0))
    }

    @Test(arguments: [FXRateKind.bankBuy, .bankSell], [("USD", "GEL"), ("GEL", "USD"), ("USD", "USD")])
    func genericResolveRejectsTheBankKinds(kind: FXRateKind, pair: (String, String)) throws {
        let table = try bankTable()
        #expect(throws: FXError.invalidRequest) {
            try FXConversion.resolve(table: table, from: pair.0, to: pair.1, asOf: (try Self.day), kind: kind)
        }
    }

    @Test func bankResolveKeepsBuyForSellingAndSellForBuyingTheCurrency() throws {
        let table = try bankTable()
        let selling = try FXConversion.bankResolve(table: table, from: "USD", to: "GEL", asOf: (try Self.day))
        #expect(selling.multiplier == ExactRational(try ExactDecimal("2.6")))
        let buying = try FXConversion.bankResolve(table: table, from: "GEL", to: "USD", asOf: (try Self.day))
        #expect(buying.multiplier == (try ExactRational.one.divided(by: ExactRational(ExactDecimal("2.7")))))
        #expect(buying.legs.map(\.evidence.kind) == [.bankSell])
    }

    @Test func sameKeyRowsWithDifferentNominalsAndEqualRatesDoNotConflict() throws {
        let rows = [
            try quote("USD", "250", provider: "A", nominal: "100"), try quote("USD", "2.5", provider: "A"),
        ]
        #expect(throws: Never.self) {
            try FXTable(source: .nbg, observations: rows, retrievedAt: Date(timeIntervalSince1970: 0))
        }
        let different = [
            try quote("USD", "250", provider: "A", nominal: "100"), try quote("USD", "2.6", provider: "A"),
        ]
        #expect(throws: FXError.conflict) {
            try FXTable(source: .nbg, observations: different, retrievedAt: Date(timeIntervalSince1970: 0))
        }
    }

    @Test func aLargeTableResolvesAtTheNewestDateWithBothLegs() throws {
        let codes = [
            "AED", "AFN", "ALL", "AMD", "ANG", "AOA", "ARS", "AUD", "AWG", "AZN", "BDT", "BGN", "BND", "BOB", "BRL",
            "BSD", "BWP", "BZD", "CAD", "CHF", "CNY", "COP", "CRC", "CZK", "DKK", "DOP", "DZD", "EGP", "ETB", "GBP",
            "GHS", "GTQ", "HKD", "HNL", "HUF", "IDR", "ILS", "INR", "JMD", "KES",
        ]
        #expect(codes.count == 40)
        func code(_ index: Int) -> String { codes[index] }
        var rows: [FXObservation] = []
        for dayOffset in 0..<400 {
            let date = try Self.day.adding(days: -dayOffset)
            for index in 0..<40 where !(index == 1 && dayOffset < 10) {
                rows.append(
                    FXObservation(
                        source: .nbg,
                        quote: try FXQuote(base: code(index), quote: "GEL", value: ExactDecimal("\(index + 2)")),
                        evidence: try FXEvidence(provider: "NBG", referenceDate: date, kind: .officialReference)))
            }
        }
        let table = try FXTable(source: .nbg, observations: rows, retrievedAt: Date(timeIntervalSince1970: 0))
        let result = try FXConversion.resolve(
            table: table, from: code(0), to: code(1), asOf: (try Self.day), kind: .officialReference)
        #expect(result.date == (try Self.day.adding(days: -10)))
        #expect(result.multiplier == (try ExactRational(numerator: ExactDecimal("2"), denominator: ExactDecimal("3"))))
    }

    @Test func bankResolveSkipsANewerDateThatLacksALeg() throws {
        func bank(_ base: String, _ value: String, _ kind: FXRateKind, offset: Int) throws -> FXObservation {
            FXObservation(
                source: .tbc, quote: try FXQuote(base: base, quote: "GEL", value: ExactDecimal(value)),
                evidence: try FXEvidence(
                    provider: "TBC", referenceDate: try Self.day.adding(days: offset), kind: kind))
        }
        let table = try FXTable(
            source: .tbc,
            observations: [
                try bank("USD", "2.6", .bankBuy, offset: 0),
                try bank("USD", "2.6", .bankBuy, offset: -1), try bank("EUR", "3", .bankSell, offset: -1),
            ], retrievedAt: Date(timeIntervalSince1970: 0))
        let result = try FXConversion.bankResolve(table: table, from: "USD", to: "EUR", asOf: (try Self.day))
        #expect(result.date == (try Self.day.adding(days: -1)))
        #expect(
            result.multiplier == (try ExactRational(numerator: ExactDecimal("2.6"), denominator: ExactDecimal("3"))))
        #expect(throws: FXError.unavailable) {
            try FXConversion.bankResolve(table: table, from: "USD", to: "GBP", asOf: (try Self.day))
        }
    }
}
