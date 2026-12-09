import Foundation
import VeyrandiCore

struct LifeCalculationFixture {
    let base: FinancialEngineFixture
    init() throws { base = try FinancialEngineFixture() }
    func event(_ purpose: ComponentPurpose, amount: String, on date: FinancialDate? = nil) throws -> LedgerEvent {
        let money = try Money(amount, currency: .usd)
        let component = try EventComponent(metadata: base.metadata, purpose: purpose, amount: money)
        let positive = [.income, .refund, .debtPrincipal].contains(purpose)
        let movement = try AccountMovement(
            metadata: base.metadata,
            component: .init(spaceID: base.metadata.spaceID, id: component.id), unit: base.unit,
            amount: positive ? money : money.negated())
        return try .init(
            metadata: base.metadata,
            dates: .init(financialDate: date ?? base.day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [component], movements: [movement]))
    }
    func source(_ events: [LedgerEvent]) throws -> FinancialLedgerRead {
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        return try .init(
            context: context,
            ledger: .init(
                spaceID: base.metadata.spaceID,
                accounts: [base.account], units: [base.unit], openings: [base.opening], events: events))
    }
}
