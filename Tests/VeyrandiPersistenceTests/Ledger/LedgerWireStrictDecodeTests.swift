import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiPersistence

@Suite("Ledger archive records that hold half a value")
struct LedgerWireStrictDecodeTests {
    private let space = SpaceID(UUID())

    @Test("A link paid in another currency keeps its obligation amount and its rate")
    func coverageInAnotherCurrencyReturnsExactly() throws {
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(
                source: "Manual", date: try FinancialDate(year: 2026, month: 11, day: 1),
                observedAt: Date(timeIntervalSince1970: 1_790_000_000), manualOverride: true))
        let coverage = try PaidCoverage(
            metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)),
            obligation: .init(spaceID: space, id: .init()),
            actualComponent: .init(spaceID: space, id: .init()),
            amounts: .init(
                obligationMoney: Money("10", currency: .eur), actualMoney: Money("20", currency: .usd),
                exchangeRate: rate))
        #expect(try WireArchiveJSON.roundTrip(LedgerWirePaymentCoverage(coverage)).value() == coverage)
    }

    @Test("A debt pause with one date is refused")
    func halfDebtPauseIsRefused() throws {
        let pause = try FinancialDateRange(
            start: FinancialDate(year: 2026, month: 12, day: 1), end: FinancialDate(year: 2027, month: 1, day: 31))
        let terms = try DebtRepaymentTerms(minimum: nil, priority: 5, pause: pause)
        let wire = LedgerWireDebtRepayment(terms)
        #expect(try WireArchiveJSON.roundTrip(wire).value() == terms)
        for key in ["pauseStart", "pauseEnd"] {
            let damaged = try WireArchiveJSON.replacing([key], with: nil, in: wire)
            #expect(throws: LedgerPersistenceError.invalidArchive, "\(key)") { try damaged.value() }
        }
    }

    @Test("A place with half a location is refused")
    func halfPlaceLocationIsRefused() throws {
        let place = try Place(
            metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)),
            name: "Synthetic market",
            location: GeoLocation(latitude: 41.7, longitude: 44.8, accuracyMeters: 12), address: nil)
        let wire = LedgerWirePlace(place)
        #expect(try WireArchiveJSON.roundTrip(wire).value() == place)
        for key in ["latitude", "longitude"] {
            let damaged = try WireArchiveJSON.replacing([key], with: nil, in: wire)
            #expect(throws: LedgerPersistenceError.invalidArchive, "\(key)") { try damaged.value() }
        }
        let noPoint = try WireArchiveJSON.replacing(
            ["longitude"], with: nil, in: WireArchiveJSON.replacing(["latitude"], with: nil, in: wire))
        #expect(throws: LedgerPersistenceError.invalidArchive) { try noPoint.value() }
    }
}
