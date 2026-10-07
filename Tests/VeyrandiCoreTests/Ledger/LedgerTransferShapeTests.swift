import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger transfer and debt shapes")
struct LedgerTransferShapeTests {
    @Test("A foreign-currency debt principal reads in the movement currency and keeps the credit side rule")
    func foreignDebtPrincipal() throws {
        let fixture = try LedgerFixture()
        let cash = try usdUnit(fixture, type: .cash)
        let card = try usdUnit(fixture, type: .credit)
        let bank = try usdUnit(fixture, type: .bank)
        let event = try debtEvent(fixture, debit: cash.unit, credit: card.unit)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [cash.account, card.account], units: [cash.unit, card.unit],
            events: [event])
        #expect(book.events == [event])
        let withoutCard = try debtEvent(fixture, debit: cash.unit, credit: bank.unit)
        #expect(throws: DomainValidationError.invalidValue("balanced debt credit side")) {
            try LedgerBook(
                spaceID: fixture.metadata.spaceID, accounts: [cash.account, bank.account],
                units: [cash.unit, bank.unit], events: [withoutCard])
        }
    }

    @Test("Principal movements net per unit before the received amount is compared")
    func principalNetting() throws {
        let fixture = try LedgerFixture()
        let first = fixture.unit
        let second = try unit(fixture, currency: .eur)
        for purpose in [ComponentPurpose.transferPrincipal, .debtPrincipal] {
            let offsetting = [(first, "-100", Currency.eur), (first, "50", .eur), (second, "50", .eur)]
            #expect(throws: DomainValidationError.invalidValue("transfer amount")) {
                try principalEvent(fixture, purpose: purpose, legs: offsetting)
            }
            _ = try principalEvent(fixture, purpose: purpose, legs: [(first, "-100", .eur), (second, "100", .eur)])
        }
        // A net-only purpose keeps its rule: one unit's offsetting movements still reconcile on the total.
        let asset = try principalEvent(
            fixture, purpose: .assetPrincipal, legs: [(first, "-150", .eur), (first, "50", .eur)], amount: "100")
        #expect(asset.movements.count == 2)
    }

    @Test("A cross-currency transfer has one net-outgoing and one net-incoming currency")
    func crossCurrencyTransferShape() throws {
        let fixture = try LedgerFixture()
        let first = fixture.unit
        let second = try unit(fixture, currency: .eur)
        let dollars = try unit(fixture, currency: .usd)
        let moreDollars = try unit(fixture, currency: .usd)
        let rubles = try unit(fixture, currency: .rub)
        let shape = DomainValidationError.invalidValue("cross-currency transfer sides")
        // Money created: the EUR side nets to zero and the USD side adds 110.
        #expect(throws: shape) {
            try principalEvent(
                fixture, purpose: .transferPrincipal,
                legs: [(first, "-100", .eur), (second, "100", .eur), (dollars, "110", .usd)], rate: "1.10")
        }
        // The USD currency mixes an incoming and an outgoing unit.
        #expect(throws: shape) {
            try principalEvent(
                fixture, purpose: .transferPrincipal,
                legs: [(first, "-100", .eur), (dollars, "200", .usd), (moreDollars, "-90", .usd)], rate: "1.10")
        }
        #expect(throws: shape) {
            try principalEvent(
                fixture, purpose: .transferPrincipal,
                legs: [(first, "-100", .eur), (dollars, "110", .usd), (rubles, "9000", .rub)], rate: "1.10",
                extraRate: ("90", .rub))
        }
        _ = try principalEvent(
            fixture, purpose: .transferPrincipal, legs: [(first, "-100", .eur), (dollars, "110", .usd)], rate: "1.10")
        let split = try principalEvent(
            fixture, purpose: .transferPrincipal,
            legs: [(first, "-60", .eur), (second, "-40", .eur), (dollars, "110", .usd)], rate: "1.10")
        #expect(split.movements.count == 3)
    }

    @Test("A cross-currency transfer with two wrong amounts reports the same error in every process")
    func crossCurrencyAmountsAreChecked() throws {
        let fixture = try LedgerFixture()
        let first = fixture.unit
        let dollars = try unit(fixture, currency: .usd)
        // Both the EUR side (90 of 100) and the USD side (100 of 110) are wrong.
        #expect(throws: DomainValidationError.invalidValue("component movement amount")) {
            try principalEvent(
                fixture, purpose: .transferPrincipal, legs: [(first, "-90", .eur), (dollars, "100", .usd)], rate: "1.10"
            )
        }
    }

    private func usdUnit(_ fixture: LedgerFixture, type: AccountType) throws -> (account: Account, unit: AccountUnit) {
        let account = try Account(metadata: fixture.metadata, name: "Synthetic \(type)", type: type)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: account.id),
            currency: .usd)
        return (account, unit)
    }

    /// A 100 EUR debt principal paid as 110 USD at an accepted 1.10 rate.
    private func debtEvent(_ fixture: LedgerFixture, debit: AccountUnit, credit: AccountUnit) throws -> LedgerEvent {
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: .debtPrincipal, amount: Money("100", currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: component.id)
        let movements = [
            try AccountMovement(
                metadata: fixture.metadata, component: reference, unit: debit, amount: Money("-110", currency: .usd)),
            try AccountMovement(
                metadata: fixture.metadata, component: reference, unit: credit, amount: Money("110", currency: .usd)),
        ]
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.10"),
            provenance: .init(source: "Synthetic accepted rate", date: date))
        return try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: date),
            content: .init(components: [component], movements: movements, annotations: .init(conversionRates: [rate])))
    }

    private func unit(_ fixture: LedgerFixture, currency: Currency) throws -> AccountUnit {
        let account = try Account(metadata: fixture.metadata, name: "Synthetic account", type: .bank)
        return try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: account.id),
            currency: currency)
    }

    /// A 100 EUR principal component booked as the given movements, with an optional accepted EUR to USD rate.
    private func principalEvent(
        _ fixture: LedgerFixture, purpose: ComponentPurpose, legs: [(AccountUnit, String, Currency)],
        amount: String = "100", rate: String? = nil, extraRate: (String, Currency)? = nil
    ) throws -> LedgerEvent {
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: purpose, amount: Money(amount, currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: component.id)
        let movements = try legs.map {
            try AccountMovement(
                metadata: fixture.metadata, component: reference, unit: $0.0,
                amount: Money($0.1, currency: $0.2))
        }
        var rates: [ExchangeRateBasis] = []
        if let rate {
            rates.append(
                try ExchangeRateBasis(
                    pair: .init(source: .eur, destination: .usd), rate: ExactDecimal(rate),
                    provenance: .init(source: "Synthetic accepted rate", date: date)))
        }
        if let extraRate {
            rates.append(
                try ExchangeRateBasis(
                    pair: .init(source: .eur, destination: extraRate.1), rate: ExactDecimal(extraRate.0),
                    provenance: .init(source: "Synthetic accepted rate", date: date)))
        }
        return try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: date),
            content: .init(components: [component], movements: movements, annotations: .init(conversionRates: rates)))
    }
}
