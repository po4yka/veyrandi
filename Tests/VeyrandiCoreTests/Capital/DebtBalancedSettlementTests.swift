import Foundation
import Testing
import VeyrandiCore

struct DebtBalancedSettlementTests {
    @Test func balancedPrincipalSettlesTheLinkedLiabilitySide() throws {
        for direction in [DebtDirection.owed, .receivable] {
            let input = try input(direction: direction, claim: "40")
            let context = try CapitalCalculationFixture.context(
                metadata: input.debt.metadata, cutoff: CapitalCalculationFixture.date(2))
            let result = try DebtEngine.evaluate(input, context: context, currentBasis: context.basis)
            #expect(result.value?.principal.value == ExactRational(try ExactDecimal("60")))
            #expect(result.value?.paid.value == ExactRational(try ExactDecimal("40")))
        }
    }

    @Test func balancedPrincipalCannotClaimAnotherLiabilitySideOrReversePayment() throws {
        for input in try [
            input(claim: "60"), input(claim: "40", linked: false), input(claim: "40", reversed: true),
            input(claim: "40", wrongAnchor: true),
        ] {
            let context = try CapitalCalculationFixture.context(
                metadata: input.debt.metadata, cutoff: CapitalCalculationFixture.date(2))
            #expect(throws: DomainValidationError.self) {
                try DebtEngine.evaluate(input, context: context, currentBasis: context.basis)
            }
        }
    }

    @Test func portfolioCapsClaimsAgainstTheSameLinkedLiabilitySide() throws {
        let first = try input(claim: "30")
        let secondDebt = try Debt(metadata: first.debt.metadata, definition: first.debt.definition)
        let original = first.settlements[0].settlement
        let secondSettlement = try DebtSettlement(
            metadata: original.metadata,
            debt: ScopedReference(spaceID: secondDebt.metadata.spaceID, id: secondDebt.id),
            kind: original.kind, amounts: original.amounts)
        let second = try DebtCalculationInput(
            debt: secondDebt, opened: first.opened,
            records: DebtCalculationRecords(
                settlements: [DatedDebtSettlement(secondSettlement, date: first.settlements[0].date)],
                events: first.events), policy: DebtCalculationPolicy(accrual: .interestFree))
        let context = try CapitalCalculationFixture.context(
            metadata: first.debt.metadata, cutoff: CapitalCalculationFixture.date(2))
        #expect(throws: DomainValidationError.self) {
            try DebtEngine.evaluatePortfolio([first, second], context: context, currentBasis: context.basis)
        }
    }

    @Test func portfolioAllowsDistinctLiabilitySidesWithoutReusingEitherSide() throws {
        let first = try input(claim: "40")
        let sixty = try ExactDecimal("60")
        let other = try #require(first.events[0].movements.first { $0.amount.amount == sixty })
        let secondDebt = try Debt(
            metadata: first.debt.metadata,
            definition: DebtDefinition(
                name: "Other debt", direction: .owed, principal: Money("100", currency: .usd),
                liabilityAccount: other.accountUnit))
        let original = first.settlements[0].settlement
        let settlement = try DebtSettlement(
            metadata: original.metadata,
            debt: ScopedReference(spaceID: secondDebt.metadata.spaceID, id: secondDebt.id), kind: original.kind,
            amounts: DebtSettlementAmounts(
                principal: Money("60", currency: .usd), interest: Money("0", currency: .usd),
                fees: Money("0", currency: .usd), actualMoney: Money("60", currency: .usd)))
        let second = try DebtCalculationInput(
            debt: secondDebt, opened: first.opened,
            records: DebtCalculationRecords(
                settlements: [DatedDebtSettlement(settlement, date: first.settlements[0].date)], events: first.events),
            policy: DebtCalculationPolicy(accrual: .interestFree))
        let context = try CapitalCalculationFixture.context(
            metadata: first.debt.metadata, cutoff: CapitalCalculationFixture.date(2))
        let result = try DebtEngine.evaluatePortfolio([first, second], context: context, currentBasis: context.basis)
        let firstReference = ScopedReference(spaceID: first.debt.metadata.spaceID, id: first.debt.id)
        let secondReference = ScopedReference(spaceID: secondDebt.metadata.spaceID, id: secondDebt.id)
        #expect(result.value?[firstReference]?.principal.value == ExactRational(try ExactDecimal("60")))
        #expect(result.value?[secondReference]?.principal.value == ExactRational(try ExactDecimal("40")))
    }

    private func input(
        direction: DebtDirection = .owed, claim: String, linked: Bool = true,
        reversed: Bool = false, wrongAnchor: Bool = false
    ) throws -> DebtCalculationInput {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let liability = try unit(metadata, name: "Linked", type: .credit)
        let other = try unit(metadata, name: "Other", type: .credit)
        let cash = try unit(metadata, name: "Cash", type: .bank)
        let anchor = ScopedReference(spaceID: metadata.spaceID, id: wrongAnchor ? cash.id : liability.id)
        let debt = try Debt(
            metadata: metadata,
            definition: DebtDefinition(
                name: "Linked debt", direction: direction, principal: Money("100", currency: .usd),
                liabilityAccount: linked ? anchor : nil))
        let component = try EventComponent(
            metadata: metadata, purpose: .debtPrincipal, amount: Money("100", currency: .usd))
        let reference = ScopedReference(spaceID: metadata.spaceID, id: component.id)
        let positiveLiability = (direction == .owed) != reversed
        let movements = try [(liability, "40"), (other, "60"), (cash, "100")].map { unit, amount in
            let money = try Money(amount, currency: .usd)
            let positive = unit.id == cash.id ? !positiveLiability : positiveLiability
            return try AccountMovement(
                metadata: metadata, component: reference, unit: unit,
                amount: positive ? money : money.negated())
        }
        let event = try LedgerEvent(
            metadata: metadata,
            dates: DateRoles(
                financialDate: CapitalCalculationFixture.date(2), recordedAt: Date(timeIntervalSince1970: 0)),
            content: LedgerEventContent(components: [component], movements: movements))
        let settlement = try DebtSettlement(
            metadata: metadata, debt: ScopedReference(spaceID: metadata.spaceID, id: debt.id),
            kind: .payment(reference),
            amounts: DebtSettlementAmounts(
                principal: Money(claim, currency: .usd), interest: Money("0", currency: .usd),
                fees: Money("0", currency: .usd), actualMoney: Money(claim, currency: .usd)))
        return try DebtCalculationInput(
            debt: debt, opened: CapitalCalculationFixture.date(),
            records: DebtCalculationRecords(
                settlements: [DatedDebtSettlement(settlement, date: event.dates.financialDate)], events: [event]),
            policy: DebtCalculationPolicy(accrual: .interestFree))
    }

    private func unit(_ metadata: RecordMetadata, name: String, type: AccountType) throws -> AccountUnit {
        let account = try Account(metadata: metadata, name: name, type: type)
        return try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: metadata.spaceID, id: account.id), currency: .usd)
    }
}
