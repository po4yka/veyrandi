import CostOfLifeCore
import Foundation
import Testing

@Suite("Ledger public boundaries")
struct LedgerBoundaryTests {
    @Test("Movement validates denomination and keeps nonzero signed values")
    func movementDenomination() throws {
        let fixture = try LedgerFixture()
        let movement = try fixture.movement("-12.50")
        #expect(movement.amount == (try Money("-12.50", currency: .eur)))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try AccountMovement(
                metadata: fixture.metadata, component: fixture.componentReference,
                unit: fixture.unit, amount: Money("5", currency: .usd)
            )
        }
    }

    @Test("An accepted event rejects incomplete classification totals")
    func classificationTotalRejected() throws {
        let fixture = try LedgerFixture()
        let component = try EventComponent(
            id: fixture.componentReference.id, metadata: fixture.metadata,
            purpose: .expense, amount: Money("120", currency: .eur)
        )
        let splits = try ["80", "39"].map {
            try ClassificationSplit(
                metadata: fixture.metadata, component: fixture.componentReference,
                amount: Money($0, currency: .eur)
            )
        }
        let movement = try fixture.movement("-120")
        let content = LedgerEventContent(components: [component], movements: [movement], classifications: splits)
        #expect(throws: (any Error).self) {
            try LedgerEvent(
                metadata: fixture.metadata,
                dates: DateRoles(financialDate: FinancialDate(year: 2026, month: 10, day: 3)),
                content: content
            )
        }
    }

    @Test("Foreign account movement needs an accepted conversion basis")
    func missingConversionRejected() throws {
        let fixture = try LedgerFixture()
        let component = try EventComponent(
            id: fixture.componentReference.id, metadata: fixture.metadata,
            purpose: .expense, amount: Money("10", currency: .usd)
        )
        let content = LedgerEventContent(components: [component], movements: [try fixture.movement("-9")])
        #expect(throws: (any Error).self) {
            try LedgerEvent(
                metadata: fixture.metadata,
                dates: DateRoles(financialDate: FinancialDate(year: 2026, month: 10, day: 3)),
                content: content
            )
        }
    }

    @Test("Expense movement matches its component amount and debit direction", arguments: ["-119", "120"])
    func invalidExpenseMovement(_ amount: String) throws {
        let fixture = try LedgerFixture()
        let component = try EventComponent(
            id: fixture.componentReference.id, metadata: fixture.metadata,
            purpose: .expense, amount: Money("120", currency: .eur)
        )
        let content = LedgerEventContent(components: [component], movements: [try fixture.movement(amount)])
        #expect(throws: (any Error).self) {
            try LedgerEvent(
                metadata: fixture.metadata,
                dates: DateRoles(financialDate: FinancialDate(year: 2026, month: 10, day: 3)),
                content: content
            )
        }
    }

    @Test("Actual component and category shares require fiat entry precision")
    func preciseFiatPartsRequired() throws {
        let fixture = try LedgerFixture()
        #expect(throws: DomainValidationError.precisionLoss) {
            try EventComponent(metadata: fixture.metadata, purpose: .expense, amount: Money("1.001", currency: .eur))
        }
        #expect(throws: DomainValidationError.precisionLoss) {
            try ClassificationSplit(
                metadata: fixture.metadata, component: fixture.componentReference,
                amount: Money("1.001", currency: .eur)
            )
        }
    }

    @Test("Conflicting precision for one fiat code is not a currency conversion")
    func sameCurrencyRateRejected() throws {
        let destination = try Currency(code: "USD", minorUnits: 3)
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        #expect(throws: DomainValidationError.invalidValue("same currency conversion")) {
            try ExchangeRateBasis(
                pair: .init(source: .usd, destination: destination), rate: .one,
                provenance: .init(source: "Synthetic rate", date: date)
            )
        }
    }

    @Test("Rate observation time must be finite")
    func rateObservationFinite() throws {
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        #expect(throws: (any Error).self) {
            try RateProvenance(source: "Synthetic rate", date: date, observedAt: Date(timeIntervalSince1970: .infinity))
        }
    }

    @Test("A zero movement cannot enter the ledger")
    func zeroMovementRejected() throws {
        let fixture = try LedgerFixture()
        #expect(throws: (any Error).self) { try fixture.movement("0") }
    }
}

struct LedgerFixture {
    let metadata: RecordMetadata
    let account: Account
    let unit: AccountUnit
    let componentReference: ScopedReference<EventComponent>
    init() throws {
        let spaceID = SpaceID()
        metadata = try RecordMetadata(spaceID: spaceID, createdAt: Date(timeIntervalSince1970: 0))
        account = try Account(metadata: metadata, name: "Synthetic cash", type: .cash)
        unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: spaceID, id: account.id), currency: .eur
        )
        componentReference = .init(spaceID: spaceID, id: .init())
    }

    func movement(_ value: String) throws -> AccountMovement {
        try AccountMovement(
            metadata: metadata, component: componentReference, unit: unit,
            amount: Money(value, currency: .eur)
        )
    }
}
