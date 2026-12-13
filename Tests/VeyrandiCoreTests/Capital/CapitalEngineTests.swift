import Foundation
import Testing
import VeyrandiCore

struct CapitalEngineTests {
    @Test func installmentCannotUseReceivablePrincipal() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let date = try FinancialDate(year: 2026, month: 1, day: 1)
        let agreementID = EntityID<InstallmentAgreement>()
        let obligation = try Obligation(
            metadata: metadata,
            terms: ObligationTerms(
                direction: .receivable, due: Money("100", currency: .usd), dueDate: date,
                owner: .installment(ScopedReference(spaceID: metadata.spaceID, id: agreementID))))
        let agreement = try InstallmentAgreement(
            id: agreementID, metadata: metadata,
            purchase: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            purchaseCost: Money("100", currency: .usd),
            principalObligations: [ScopedReference(spaceID: metadata.spaceID, id: obligation.id)])
        #expect(throws: DomainValidationError.invalidValue("installment principal obligation")) {
            try agreement.validatePrincipal([obligation])
        }
    }
}

extension CapitalEngineTests {
    @Test func equalInstallmentsCarryOnlyFinalResidual() throws {
        let dates = try [1, 2, 3].map { try CapitalCalculationFixture.date($0) }
        let lines = try InstallmentEngine.schedule(
            purchase: Money("100", currency: .usd), dates: dates,
            interest: [Money("1", currency: .usd), Money("1", currency: .usd), Money("1", currency: .usd)],
            fees: [Money("0.50", currency: .usd), Money("0", currency: .usd), Money("2", currency: .usd)])
        #expect(lines.map { $0.principal.amount } == (try ["33.33", "33.33", "33.34"].map(ExactDecimal.init)))
        #expect(
            try lines.reduce(Money("0", currency: .usd)) { try $0.adding($1.principal) } == Money("100", currency: .usd)
        )
        #expect(lines.map(\.interest.amount) == (try ["1", "1", "1"].map(ExactDecimal.init)))
        #expect(lines.map(\.fees.amount) == (try ["0.50", "0", "2"].map(ExactDecimal.init)))
        #expect(try lines.map { try $0.total.amount } == (try ["34.83", "34.33", "36.34"].map(ExactDecimal.init)))
    }
}

extension CapitalEngineTests {
    @Test func annuityRoundsPeriodicInterestAndAdjustsFinalPayment() throws {
        let dates = try [1, 2, 3].map { try CapitalCalculationFixture.date($0, month: 2) }
        let lines = try InstallmentEngine.amortization(
            principal: Money("1000", currency: .usd),
            periodRate: ExactDecimal("0.01"), dates: dates)
        let payments = try lines.map { try $0.payment.amount }
        #expect(payments == (try ["340.02", "340.02", "340.03"].map(ExactDecimal.init)))
        #expect(lines.map { $0.interest.amount } == (try ["10", "6.70", "3.37"].map(ExactDecimal.init)))
        #expect(lines.last?.remainingPrincipal.isZero == true)
        let zero = try InstallmentEngine.amortization(
            principal: Money("100", currency: .usd),
            periodRate: ExactDecimal.zero, dates: dates)
        #expect(zero.map { $0.principal.amount } == (try ["33.33", "33.33", "33.34"].map(ExactDecimal.init)))
    }
}
