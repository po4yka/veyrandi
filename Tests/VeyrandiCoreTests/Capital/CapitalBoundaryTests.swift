import Foundation
import Testing
import VeyrandiCore

struct CapitalBoundaryTests {
    @Test func installmentsReconcilePurchaseCostOnce() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let agreementID = EntityID<InstallmentAgreement>()
        let owner = ObligationOwner.installment(ScopedReference(spaceID: metadata.spaceID, id: agreementID))
        let first = try Obligation(
            metadata: metadata,
            terms: ObligationTerms(direction: .payable, due: Money("60", currency: .eur), dueDate: date, owner: owner))
        let second = try Obligation(
            metadata: metadata,
            terms: ObligationTerms(direction: .payable, due: Money("40", currency: .eur), dueDate: date, owner: owner))
        let refs = [first, second].map { ScopedReference(spaceID: metadata.spaceID, id: $0.id) }
        let agreement = try InstallmentAgreement(
            id: agreementID, metadata: metadata, purchase: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            purchaseCost: Money("100", currency: .eur), principalObligations: refs)
        try agreement.validatePrincipal([first, second])
        #expect(throws: DomainValidationError.self) { try agreement.validatePrincipal([first]) }
        let wrong = try InstallmentAgreement(
            id: agreementID, metadata: metadata, purchase: agreement.purchase,
            purchaseCost: Money("101", currency: .eur), principalObligations: refs)
        #expect(throws: DomainValidationError.invalidValue("installment principal total")) {
            try wrong.validatePrincipal([first, second])
        }
    }

    @Test(arguments: OwnerKind.allCases)
    func installmentPrincipalMustBeOwnedByTheAgreement(kind: OwnerKind) throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let agreementID = EntityID<InstallmentAgreement>()
        let own = ObligationOwner.installment(ScopedReference(spaceID: metadata.spaceID, id: agreementID))
        let foreign: ObligationOwner =
            switch kind {
            case .independent: .independent
            case .debt: .debt(ScopedReference(spaceID: metadata.spaceID, id: EntityID()))
            case .otherAgreement: .installment(ScopedReference(spaceID: metadata.spaceID, id: EntityID()))
            }
        let owned = try Obligation(
            metadata: metadata,
            terms: ObligationTerms(direction: .payable, due: Money("60", currency: .eur), dueDate: date, owner: own))
        let stray = try Obligation(
            metadata: metadata,
            terms: ObligationTerms(
                direction: .payable, due: Money("40", currency: .eur), dueDate: date, owner: foreign))
        let agreement = try InstallmentAgreement(
            id: agreementID, metadata: metadata, purchase: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            purchaseCost: Money("100", currency: .eur),
            principalObligations: [owned, stray].map { ScopedReference(spaceID: metadata.spaceID, id: $0.id) })
        #expect(throws: DomainValidationError.invalidValue("installment principal owner")) {
            try agreement.validatePrincipal([owned, stray])
        }
    }

    enum OwnerKind: CaseIterable { case independent, debt, otherAgreement }

    @Test func lotsPreserveUnknownBasisAndRejectOverdisposal() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let lot = try CostLot(
            metadata: metadata, position: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            basis: LotBasis(acquired: FinancialDate(year: 2026, month: 10, day: 3), quantity: ExactDecimal("2")))
        #expect(lot.basis.cost == nil)
        let disposal = try LotDisposal(
            metadata: metadata, lot: ScopedReference(spaceID: metadata.spaceID, id: lot.id),
            trade: ScopedReference(spaceID: metadata.spaceID, id: EntityID()), quantity: ExactDecimal("3"))
        #expect(throws: DomainValidationError.self) { try lot.remainingQuantity(after: [disposal]) }
        #expect(try lot.remainingQuantity(after: []) == ExactDecimal("2"))
    }

    @Test func absentQuoteDoesNotBecomeZeroValuation() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let input = try ValuationInput(
            metadata: metadata, position: ScopedReference(spaceID: metadata.spaceID, id: EntityID()))
        #expect(input.quote == nil)
        #expect(input.reportingRate == nil)
        #expect(throws: DomainValidationError.self) {
            try PositionBasis(quantity: ExactDecimal("-1"), asOf: FinancialDate(year: 2026, month: 10, day: 3))
        }
    }

    @Test func depositRateAndQuoteDatesAreChecked() throws {
        #expect(throws: DomainValidationError.self) { try DepositPolicy(annualRate: ExactDecimal("-0.01")) }
        #expect(throws: DomainValidationError.self) {
            try DepositPolicy(annualRate: ExactDecimal("0.05"), userTaxRate: ExactDecimal("1.1"))
        }
        let policy = try DepositPolicy(
            annualRate: ExactDecimal("0.05"), interest: .compound(capitalization: .monthly(every: 1, day: 31)),
            dayCount: .actual360)
        #expect(policy.dayCount == .actual360)
        #expect(throws: DomainValidationError.self) {
            try PriceBasis(
                unitPrice: Money("1", currency: .eur), financialDate: FinancialDate(year: 2026, month: 10, day: 3),
                observedAt: Date(timeIntervalSince1970: 10), expiresAt: Date(timeIntervalSince1970: 9), origin: .manual)
        }
    }

    @Test func principalInterestAndNoncashSettlementStayDistinct() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let amounts = try DebtSettlementAmounts(
            principal: Money("100", currency: .eur), interest: Money("5", currency: .eur),
            fees: Money("2", currency: .eur))
        let settlement = try DebtSettlement(
            metadata: metadata, debt: ScopedReference(spaceID: metadata.spaceID, id: EntityID()), kind: .writeOff,
            amounts: amounts)
        #expect(settlement.amounts.principal == (try Money("100", currency: .eur)))
        #expect(settlement.amounts.actualMoney == nil)
        #expect(throws: DomainValidationError.self) {
            try DebtSettlement(
                metadata: metadata, debt: settlement.debt,
                kind: .payment(ScopedReference(spaceID: metadata.spaceID, id: EntityID())), amounts: amounts)
        }
    }
}
