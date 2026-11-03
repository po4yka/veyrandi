import Foundation
import Testing
@testable import VeyrandiCore

private typealias DiscoveryCandidates = [SubscriptionDiscoveryCandidate]

/// Candidate order, the read basis check, and the cadence and range guards of subscription discovery.
@Suite("Subscription discovery order and read basis")
struct SubscriptionDiscoveryOrderTests {
    /// Charges of several merchants in USD and EUR on one ledger.
    private struct Charges {
        let finance: FinancialEngineFixture
        let euroUnit: AccountUnit
        var merchants: [Counterparty] = []
        var events: [LedgerEvent] = []

        init() throws {
            finance = try FinancialEngineFixture()
            euroUnit = try AccountUnit(
                metadata: finance.metadata,
                account: .init(spaceID: finance.metadata.spaceID, id: finance.account.id), currency: .eur)
        }

        /// Adds a merchant whose identifier ends with `digit`, so the expected order is known.
        mutating func merchant(_ digit: Int) throws -> ScopedReference<Counterparty> {
            let id = try #require(UUID(uuidString: "00000000-0000-0000-0000-00000000000\(digit)"))
            let merchant = try Counterparty(id: EntityID(id), metadata: finance.metadata, name: "Service \(digit)")
            merchants.append(merchant)
            return .init(spaceID: finance.metadata.spaceID, id: merchant.id)
        }

        mutating func charge(
            _ merchant: ScopedReference<Counterparty>, _ amount: String, _ date: (Int, Int, Int),
            currency: Currency = .usd
        ) throws {
            let money = try Money(amount, currency: currency)
            let part = try EventComponent(
                metadata: finance.metadata, purpose: .expense, amount: money, counterparty: merchant)
            let movement = try AccountMovement(
                metadata: finance.metadata, component: .init(spaceID: finance.metadata.spaceID, id: part.id),
                unit: currency == .eur ? euroUnit : finance.unit, amount: money.negated())
            events.append(
                try LedgerEvent(
                    metadata: finance.metadata,
                    dates: DateRoles(
                        financialDate: FinancialDate(year: date.0, month: date.1, day: date.2),
                        recordedAt: finance.metadata.createdAt),
                    content: LedgerEventContent(components: [part], movements: [movement])))
        }

        func ledger() throws -> LedgerBook {
            try LedgerBook(
                spaceID: finance.metadata.spaceID, accounts: [finance.account], units: [finance.unit, euroUnit],
                openings: [finance.opening], events: events, catalog: .init(counterparties: merchants))
        }

        func evaluate(ledger: LedgerBook? = nil, basis: CalculationReadBasis? = nil) throws -> DiscoveryCandidates {
            let basis = basis ?? finance.basis
            let context = try FinancialCalculationContext(basis: basis, cutoff: finance.day, reportingCurrency: .usd)
            return try SubscriptionDiscovery.evaluate(
                ledger: ledger ?? self.ledger(), tracked: [], context: context, current: basis
            ).value ?? []
        }
    }

    @Test("Candidates are ordered by merchant, then currency, then cadence")
    func candidateOrder() throws {
        var charges = try Charges()
        let later = try charges.merchant(2)
        let earlier = try charges.merchant(1)
        for month in 1...3 { try charges.charge(later, "9.99", (2026, month, 5)) }
        for month in 1...3 {
            try charges.charge(earlier, "12", (2026, month, 10))
            try charges.charge(earlier, "8", (2026, month, 12), currency: .eur)
        }
        // One merchant and currency with three amount clusters: weekly, monthly and yearly.
        for day in [1, 8, 15, 22] { try charges.charge(earlier, "1", (2026, 7, day)) }
        for year in 2024...2026 { try charges.charge(earlier, "500", (year, 3, 1)) }
        let candidates = try charges.evaluate()
        let order = candidates.map { [$0.pattern.merchant.id.rawValue.uuidString, $0.pattern.currency.code] }
        #expect(
            order == [
                [earlier.id.rawValue.uuidString, "EUR"], [earlier.id.rawValue.uuidString, "USD"],
                [earlier.id.rawValue.uuidString, "USD"], [earlier.id.rawValue.uuidString, "USD"],
                [later.id.rawValue.uuidString, "USD"],
            ])
        #expect(candidates.map(\.pattern.cadence) == [.months(1), .days(7), .months(1), .years(1), .months(1)])
        let yearly = try #require(candidates.first { $0.pattern.cadence == .years(1) })
        #expect(yearly.first == (try FinancialDate(year: 2024, month: 3, day: 1)))
        #expect(yearly.last == (try FinancialDate(year: 2026, month: 3, day: 1)))
        #expect(yearly.chargeRange.target?.amount == (try ExactDecimal("500")))
    }

    @Test("A ledger of another space or another store generation than the read basis is a conflict")
    func readBasisMismatch() throws {
        var charges = try Charges()
        let merchant = try charges.merchant(1)
        for month in 1...3 { try charges.charge(merchant, "9.99", (2026, month, 5)) }
        #expect(try charges.evaluate().count == 1)
        #expect(throws: DomainValidationError.conflict) {
            try charges.evaluate(ledger: LedgerBook(spaceID: SpaceID()))
        }
        let basis = charges.finance.basis
        let advanced = try CalculationReadBasis(
            spaceID: basis.spaceID, principal: basis.principal, storeID: basis.storeID,
            storeGeneration: Revision(1), accessRevision: basis.accessRevision)
        #expect(throws: DomainValidationError.conflict) { try charges.evaluate(basis: advanced) }
    }
}
