import Testing
import VeyrandiCore

extension DebtCalculationTests {
    private var interestFree: DebtCalculationPolicy { DebtCalculationPolicy(accrual: .interestFree) }

    @Test func trashedSettlementBeforeOpeningOrInAnotherCurrencyIsIgnored() throws {
        let fixture = try DebtFixture(principal: "100")
        let early = try fixture.noncash(.writeOff, principal: "10", on: -3, state: .trashedNow)
        let record = try RecordMetadata.fixture(spaceID: fixture.metadata.spaceID, state: .trashedNow)
        let euro = try DebtSettlement(
            metadata: record, debt: fixture.reference, kind: .writeOff,
            amounts: DebtSettlementAmounts(
                principal: Money("10", currency: .eur), interest: Money("0", currency: .eur),
                fees: Money("0", currency: .eur)))
        let foreign = DatedDebtSettlement(euro, date: try fixture.day(2))
        let input = try fixture.input(settlements: [early, foreign], policy: interestFree)
        let single = try fixture.evaluate(input, cutoff: 5)
        #expect(single.value?.principal.value == (try exact("100")))
        #expect(single.value?.writtenOff.value == .zero)
        let context = try fixture.context(cutoff: fixture.day(5))
        let portfolio = try DebtEngine.evaluatePortfolio([input], context: context, currentBasis: context.basis)
        #expect(portfolio.value?[fixture.reference]?.principal.value == (try exact("100")))
    }

    @Test func trashedSettlementKeepsItsIdentityAndScopeChecks() throws {
        let fixture = try DebtFixture(principal: "100")
        let otherSpace = SpaceID()
        let foreignRecord = try RecordMetadata.fixture(spaceID: otherSpace, state: .trashedNow)
        let settlement = try DebtSettlement(
            metadata: foreignRecord, debt: ScopedReference(spaceID: otherSpace, id: fixture.debt.id), kind: .writeOff,
            amounts: DebtSettlementAmounts(
                principal: Money("10", currency: .usd), interest: Money("0", currency: .usd),
                fees: Money("0", currency: .usd)))
        let input = try fixture.input(
            settlements: [DatedDebtSettlement(settlement, date: fixture.day(2))], policy: interestFree)
        #expect(throws: DomainValidationError.scopeMismatch) { try fixture.evaluate(input, cutoff: 5) }
        let other = try DebtFixture(principal: "100", space: fixture.metadata.spaceID)
        let wrongDebt = try other.noncash(.writeOff, principal: "10", on: 2, state: .trashedNow)
        let mixed = try fixture.input(settlements: [wrongDebt], policy: interestFree)
        #expect(throws: DomainValidationError.invalidValue("dated debt settlement")) {
            try fixture.evaluate(mixed, cutoff: 5)
        }
    }
}
