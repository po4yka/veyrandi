import Testing
import VeyrandiCore

/// Foreign-currency payments: the actual is EUR, the debt is USD and the accepted rate is 0.333 USD per EUR.
extension DebtBalancedSettlementTests {
    @Test func equalForeignPortionsShareTheRoundedTotalByLargestRemainder() throws {
        // 3 x EUR 1.00 converts to USD 0.999, rounded once to 1.00. Each portion is exactly 0.333.
        // Floors are 0.33 each, one cent is left over, and the tie goes to principal.
        let accepted = try foreignPayment(sources: ("1.00", "1.00", "1.00"), targets: ("0.34", "0.33", "0.33"))
        #expect(try evaluate(accepted).paid.value == (try exact("1")))
        for targets in [("0.33", "0.34", "0.33"), ("0.33", "0.33", "0.34"), ("0.35", "0.33", "0.32")] {
            let wrong = try foreignPayment(sources: ("1.00", "1.00", "1.00"), targets: targets)
            #expect(throws: DomainValidationError.invalidValue("converted coverage")) { try evaluate(wrong) }
        }
    }

    @Test func foreignPortionsThatAlreadyRoundToTheTotalStayAccepted() throws {
        // EUR 1.00 -> 0.333 and EUR 2.00 -> 0.666, total 0.999 -> 1.00. Half-even per portion gives 0.33 and 0.67.
        let accepted = try foreignPayment(sources: ("1.00", "2.00", "0"), targets: ("0.33", "0.67", "0"))
        #expect(try evaluate(accepted).paid.value == (try exact("1")))
        let wrong = try foreignPayment(sources: ("1.00", "2.00", "0"), targets: ("0.34", "0.66", "0"))
        #expect(throws: DomainValidationError.invalidValue("converted coverage")) { try evaluate(wrong) }
    }

    @Test func singleForeignPortionKeepsPlainRounding() throws {
        // EUR 10.00 * 0.333 = 3.33 exactly.
        let accepted = try foreignPayment(sources: ("10.00", "0", "0"), targets: ("3.33", "0", "0"))
        #expect(try evaluate(accepted).paid.value == (try exact("3.33")))
    }

    private func evaluate(_ input: DebtCalculationInput) throws -> DebtPosition {
        let context = try CapitalCalculationFixture.context(
            metadata: input.debt.metadata, cutoff: CapitalCalculationFixture.date(2))
        let result = try DebtEngine.evaluate(input, context: context, currentBasis: context.basis)
        return try #require(result.value)
    }

    private func foreignPayment(
        sources: (String, String, String), targets: (String, String, String)
    ) throws -> DebtCalculationInput {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(name: "Loan", direction: .owed, principal: Money("100", currency: .usd)))
        let account = try Account(metadata: metadata, name: "Euro cash", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: metadata.spaceID, id: account.id), currency: .eur)
        let portions: [(ComponentPurpose, String)] = [
            (.debtPrincipal, sources.0), (.interest, sources.1), (.fee, sources.2),
        ]
        let components = try portions.compactMap { purpose, amount -> EventComponent? in
            let money = try Money(amount, currency: .eur)
            return money.isPositive ? try EventComponent(metadata: metadata, purpose: purpose, amount: money) : nil
        }
        let movements = try components.map {
            try AccountMovement(
                metadata: metadata, component: ScopedReference(spaceID: metadata.spaceID, id: $0.id), unit: unit,
                amount: $0.amount.negated())
        }
        let date = try CapitalCalculationFixture.date(2)
        let event = try LedgerEvent(
            metadata: metadata, dates: DateRoles(financialDate: date),
            content: LedgerEventContent(components: components, movements: movements))
        let actual = try components.reduce(Money("0", currency: .eur)) { try $0.adding($1.amount) }
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("0.333"),
            provenance: RateProvenance(source: "Synthetic accepted rate", date: date))
        let settlement = try DebtSettlement(
            metadata: metadata, debt: ScopedReference(spaceID: metadata.spaceID, id: debt.id),
            kind: .payment(ScopedReference(spaceID: metadata.spaceID, id: components[0].id)),
            amounts: DebtSettlementAmounts(
                principal: Money(targets.0, currency: .usd), interest: Money(targets.1, currency: .usd),
                fees: Money(targets.2, currency: .usd), actualMoney: actual, exchangeRate: rate))
        let parts = try components.map {
            try DebtActualPart(
                component: ScopedReference(spaceID: metadata.spaceID, id: $0.id), actualMoney: $0.amount)
        }
        return try DebtCalculationInput(
            debt: debt, opened: CapitalCalculationFixture.date(),
            records: DebtCalculationRecords(
                settlements: [DatedDebtSettlement(settlement, date: date, actualParts: parts)], events: [event]),
            policy: DebtCalculationPolicy(accrual: .interestFree))
    }
}
