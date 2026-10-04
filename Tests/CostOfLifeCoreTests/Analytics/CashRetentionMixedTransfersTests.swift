import CostOfLifeCore
import Testing

struct CashRetentionMixedTransfersTests {
    @Test(arguments: [false, true])
    func mixedExchangeNeedsAnExplicitReviewedAllocation(reviewed: Bool) throws {
        let fixture = try FinancialEngineFixture()
        let metadata = fixture.metadata
        let currencies: [Currency] = [.usd, .eur, try Currency(code: "GBP", minorUnits: 2)]
        let accounts = try currencies.map { try Account(metadata: metadata, name: $0.code, type: .bank) }
        let units = try zip(accounts, currencies).map {
            try AccountUnit(metadata: metadata, account: .init(spaceID: metadata.spaceID, id: $0.id), currency: $1)
        }
        let usd = try #require(units.first)
        let eur = units[1]
        let gbp = units[2]
        let incoming = try [
            credit(fixture, unit: usd, day: fixture.day),
            credit(fixture, unit: eur, day: fixture.day.adding(days: 3)),
        ]
        let components = try currencies.map {
            try EventComponent(
                metadata: metadata, purpose: .transferPrincipal,
                amount: Money("100", currency: $0))
        }
        let movements = try zip(units, components).enumerated().map { index, pair in
            try AccountMovement(
                metadata: metadata, component: .init(spaceID: metadata.spaceID, id: pair.1.id), unit: pair.0,
                amount: Money(index == 2 ? "100" : "-100", currency: pair.0.currency))
        }
        let transfer = try LedgerEvent(
            metadata: metadata,
            dates: DateRoles(financialDate: fixture.day.adding(days: 5), recordedAt: metadata.createdAt),
            content: LedgerEventContent(components: components, movements: movements))
        let expenseComponent = try EventComponent(
            metadata: metadata, purpose: .expense, amount: Money("100", currency: gbp.currency))
        let expenseMovement = try AccountMovement(
            metadata: metadata,
            component: .init(spaceID: metadata.spaceID, id: expenseComponent.id), unit: gbp,
            amount: Money("-100", currency: gbp.currency))
        let cutoff = try fixture.day.adding(days: 7)
        let expense = try LedgerEvent(
            metadata: metadata,
            dates: DateRoles(financialDate: cutoff, recordedAt: metadata.createdAt),
            content: LedgerEventContent(components: [expenseComponent], movements: [expenseMovement]))
        let openings = try units.map {
            try AccountOpening(
                metadata: metadata, unit: $0,
                amount: Money("0", currency: $0.currency), date: fixture.day)
        }
        let book = try LedgerBook(
            spaceID: metadata.spaceID, accounts: accounts, units: units, openings: openings,
            events: incoming + [transfer, expense])
        let context = try FinancialCalculationContext(basis: fixture.basis, cutoff: cutoff, reportingCurrency: .usd)
        let weights = try Dictionary(
            uniqueKeysWithValues: movements.map {
                ($0.id, try ExactRational(ExactDecimal($0.amount.isPositive ? "2" : "1")))
            })
        let result = try CashRetentionEngine.evaluate(
            read: CashRetentionRead(context: context, ledger: book), current: fixture.basis,
            request: CashRetentionRequest(
                window: FinancialDateRange(start: fixture.day, end: cutoff),
                transferWeights: reviewed ? weights : [:]))
        let summary = try #require(result.value?.summaries.first { $0.currency == gbp.currency })
        if reviewed {
            #expect(try summary.weightedAgeDays == ExactRational(ExactDecimal("5.5")))
            #expect(result.gaps.isEmpty)
        } else {
            #expect(summary.weightedAgeDays == nil)
            #expect(try summary.unknownConsumed.value == ExactRational(ExactDecimal("100")))
            #expect(!result.gaps.isEmpty)
        }
    }

    func credit(_ fixture: FinancialEngineFixture, unit: AccountUnit, day: FinancialDate) throws -> LedgerEvent {
        let money = try Money("100", currency: unit.currency)
        let component = try EventComponent(metadata: fixture.metadata, purpose: .income, amount: money)
        let movement = try AccountMovement(
            metadata: fixture.metadata,
            component: .init(spaceID: fixture.metadata.spaceID, id: component.id), unit: unit, amount: money)
        return try LedgerEvent(
            metadata: fixture.metadata, dates: DateRoles(financialDate: day, recordedAt: fixture.metadata.createdAt),
            content: LedgerEventContent(components: [component], movements: [movement]))
    }
}
