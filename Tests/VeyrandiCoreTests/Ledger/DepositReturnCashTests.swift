import Foundation
import Testing
import VeyrandiCore

/// USD 100 at 0.915 paid EUR 91.50 from an EUR unit. Each return states its USD share and its EUR cash.
struct DepositReturnCashTests {
    private let fixture: LedgerFixture
    private let deposit: LedgerEvent
    private let rate: ExchangeRateBasis
    private let day: FinancialDate

    init() throws {
        fixture = try LedgerFixture()
        day = try FinancialDate(year: 2026, month: 10, day: 3)
        rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.915"),
            provenance: .init(source: "Accepted", date: day))
        deposit = try Self.event(fixture, day, .depositExposure, usd: "100", eur: "-91.50", rates: [rate], settles: nil)
    }

    private func event(
        _ purpose: ComponentPurpose, usd: String, eur: String, rates: [ExchangeRateBasis],
        settles: LedgerEvent? = nil
    ) throws -> LedgerEvent {
        try Self.event(fixture, day, purpose, usd: usd, eur: eur, rates: rates, settles: settles)
    }

    private static func event(
        _ fixture: LedgerFixture, _ day: FinancialDate, _ purpose: ComponentPurpose, usd: String, eur: String,
        rates: [ExchangeRateBasis], settles: LedgerEvent?
    ) throws -> LedgerEvent {
        let space = fixture.metadata.spaceID
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: purpose, amount: Money(usd, currency: .usd))
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: space, id: component.id), unit: fixture.unit,
            amount: Money(eur, currency: .eur))
        return try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: day),
            content: .init(
                components: [component], movements: [movement],
                annotations: .init(
                    conversionRates: rates, settles: settles.map { .init(spaceID: space, id: $0.id) })))
    }

    private func accept(_ value: LedgerEvent, in book: LedgerBook) throws -> LedgerBook {
        let expected = book.events.first { $0.id == value.id }.map {
            ExpectedLedgerRevision(
                target: .event(.init(spaceID: value.metadata.spaceID, id: value.id)), revision: $0.metadata.revision)
        }
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: value.id.rawValue.uuidString + "\(value.metadata.revision.rawValue)",
                expectedRevisions: expected.map { [$0] } ?? []),
            operations: [.event(value)], authorDeviceID: UUID())
        return try book.applying(command, at: Date(timeIntervalSince1970: 100)).book
    }

    private func book(_ events: [LedgerEvent] = []) throws -> LedgerBook {
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("500", currency: .eur), date: day)
        return try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [opening], events: [deposit] + events)
    }

    private func settlement(_ usd: String, _ eur: String) throws -> LedgerEvent {
        try event(.depositReturn, usd: usd, eur: eur, rates: [rate], settles: deposit)
    }

    @Test func aReturnMovesTheExactTotalLessEarlierCash() throws {
        var book = try book()
        book = try accept(settlement("33.33", "30.50"), in: book)
        // Each return's own rounding would be 30.50: 60.9939 EUR is 60.99 in total.
        #expect(throws: DomainValidationError.invalidValue("component movement amount")) {
            try accept(settlement("33.33", "30.50"), in: book)
        }
        book = try accept(settlement("33.33", "30.49"), in: book)
        // Own rounding would be 30.51, and it is also the difference from the exact total here.
        book = try accept(settlement("33.34", "30.51"), in: book)
        #expect(
            try book.balance(for: .init(spaceID: fixture.metadata.spaceID, id: fixture.unit.id), asOf: day).basis
                == .anchored(Money("500", currency: .eur)))
    }

    @Test func aReturnBeyondItsRoundingIsRefused() throws {
        #expect(throws: DomainValidationError.invalidValue("component movement amount")) {
            try accept(settlement("0.01", "91.50"), in: book())
        }
    }

    @Test func aLoadedLedgerKeepsSettlementsInsideTheDeposit() throws {
        #expect(throws: DomainValidationError.invalidValue("settlement amount")) {
            try book([settlement("0.01", "9000")])
        }
        #expect(throws: DomainValidationError.invalidValue("settlement amount")) {
            try book([settlement("100.01", "91.50")])
        }
        _ = try book([settlement("33.33", "30.50")])
    }

    /// A fee in the deposit event is not cash that a return can bring back.
    @Test func theCashLimitIgnoresAFeeOfTheDeposit() throws {
        let space = fixture.metadata.spaceID
        let fee = try EventComponent(metadata: fixture.metadata, purpose: .fee, amount: Money("5", currency: .eur))
        let exposure = try EventComponent(
            metadata: fixture.metadata, purpose: .depositExposure, amount: Money("100", currency: .usd))
        let movements = try [(fee, "-5"), (exposure, "-91.50")].map { part, amount in
            try AccountMovement(
                metadata: fixture.metadata, component: .init(spaceID: space, id: part.id), unit: fixture.unit,
                amount: Money(amount, currency: .eur))
        }
        let withFee = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: day),
            content: .init(
                components: [fee, exposure], movements: movements, annotations: .init(conversionRates: [rate])))
        let over = try event(.depositReturn, usd: "100", eur: "96.50", rates: [rate], settles: withFee)
        #expect(throws: DomainValidationError.invalidValue("settlement amount")) {
            try book([withFee, over])
        }
    }

    @Test func aSettlementNeedsADeposit() throws {
        let expense = try event(.expense, usd: "100", eur: "-91.50", rates: [rate])
        let wrong = try event(.depositReturn, usd: "1", eur: "1", rates: [rate], settles: expense)
        #expect(throws: DomainValidationError.invalidState("deposit source")) {
            try book([expense, wrong])
        }
    }

    @Test func aReturnStatesTheRateOfItsDeposit() throws {
        let other = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Other", date: day))
        let wrongRate = try event(.depositReturn, usd: "33.33", eur: "30.50", rates: [other], settles: deposit)
        #expect(throws: DomainValidationError.invalidValue("component movement amount")) {
            try accept(wrongRate, in: book())
        }
    }

    @Test func aReturnCannotMoveToAnotherDepositWithItsCash() throws {
        let lower = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Other", date: day))
        let other = try event(.depositExposure, usd: "100", eur: "-50", rates: [lower])
        let first = try settlement("33.33", "30.50")
        let book = try accept(first, in: book([other]))
        let moved = try LedgerEvent(
            id: first.id, metadata: first.metadata, dates: first.dates,
            content: .init(
                components: first.components, movements: first.movements,
                annotations: .init(
                    conversionRates: [lower], settles: .init(spaceID: fixture.metadata.spaceID, id: other.id))))
        #expect(throws: DomainValidationError.invalidValue("component movement amount")) {
            try accept(moved, in: book)
        }
    }

    @Test func aNoteEditKeepsADriftedMovement() throws {
        let first = try settlement("33.33", "30.50")
        var book = try accept(first, in: book())
        let second = try settlement("33.33", "30.49")
        book = try accept(second, in: book)
        let edited = try LedgerEvent(
            id: first.id, metadata: first.metadata, dates: first.dates,
            content: .init(
                components: first.components, movements: first.movements,
                annotations: .init(
                    note: "Lease", conversionRates: first.content.conversionRates,
                    settles: first.content.annotations.settles)))
        // Alone it no longer equals the exact total less earlier cash, but its money did not change.
        book = try accept(edited, in: book)
        #expect(book.events.first { $0.id == first.id }?.content.note == "Lease")
    }

    @Test func aDepositAcceptsTheExactInverseRate() throws {
        let inverse = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("3"),
            provenance: .init(source: "Accepted", date: day))
        // 100 / 3 EUR is 33.33 after half-even rounding at the minor unit.
        _ = try event(.depositExposure, usd: "100", eur: "-33.33", rates: [inverse])
        #expect(throws: DomainValidationError.invalidValue("component movement amount")) {
            try event(.depositExposure, usd: "100", eur: "-33.34", rates: [inverse])
        }
    }

    @Test func otherEntriesKeepTheirDirectRate() throws {
        let inverse = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("2"),
            provenance: .init(source: "Accepted", date: day))
        #expect(throws: DomainValidationError.missingReference("accepted conversion basis")) {
            try event(.expense, usd: "100", eur: "-50", rates: [inverse])
        }
    }

    @Test func aReturnWithoutADepositKeepsItsOwnConversion() throws {
        _ = try event(.depositReturn, usd: "33.34", eur: "30.51", rates: [rate])
        #expect(throws: DomainValidationError.invalidValue("component movement amount")) {
            try event(.depositReturn, usd: "33.34", eur: "30.50", rates: [rate])
        }
    }

    @Test func aZeroReturnStaysRefused() throws {
        #expect(throws: DomainValidationError.invalidValue("zero money movement")) {
            try event(.depositReturn, usd: "0.01", eur: "0", rates: [rate], settles: deposit)
        }
    }
}
