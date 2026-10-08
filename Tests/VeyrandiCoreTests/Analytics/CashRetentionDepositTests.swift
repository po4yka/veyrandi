import Foundation
import Testing
import VeyrandiCore

struct CashRetentionDepositTests {
    // F50: the cash of a deposit leaves with its exposure. A later retention moves no cash and consumes no lot.
    @Test func retainedDepositAfterAnExposureConsumesNoCashAgain() throws {
        let fixture = try FinancialEngineFixture()
        func event(_ purpose: ComponentPurpose, _ amount: String, movement: String, days: Int) throws -> LedgerEvent {
            let component = try EventComponent(
                metadata: fixture.metadata, purpose: purpose, amount: Money(amount, currency: .usd))
            let moved = try AccountMovement(
                metadata: fixture.metadata, component: .init(spaceID: fixture.metadata.spaceID, id: component.id),
                unit: fixture.unit, amount: Money(movement, currency: .usd))
            return try LedgerEvent(
                metadata: fixture.metadata,
                dates: DateRoles(financialDate: fixture.day.adding(days: days), recordedAt: fixture.metadata.createdAt),
                content: LedgerEventContent(components: [component], movements: [moved]))
        }
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("0", currency: .usd), date: fixture.day)
        let exposure = try event(.depositExposure, "500", movement: "-500", days: 1)
        let retention = try event(.retainedDeposit, "200", movement: "0", days: 3)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [opening],
            events: [CashRetentionTests().receipt(fixture, "1000", on: fixture.day), exposure, retention])
        let cutoff = try fixture.day.adding(days: 3)
        let context = try FinancialCalculationContext(basis: fixture.basis, cutoff: cutoff, reportingCurrency: .usd)
        let request = try CashRetentionRequest(window: FinancialDateRange(start: fixture.day, end: cutoff))
        #expect(!request.spendingPurposes.contains(.retainedDeposit))
        let result = try CashRetentionEngine.evaluate(
            read: CashRetentionRead(context: context, ledger: book), current: fixture.basis, request: request)
        let value = try #require(result.value)
        #expect(result.gaps.isEmpty)
        // Only the exposure consumed cash, once, 500 of the dated receipt.
        #expect(value.consumed.map(\.purpose) == [.depositExposure])
        #expect(try value.consumed.first?.lot.amount.value == ExactRational(ExactDecimal("500")))
        #expect(value.deficits.isEmpty)
    }
}
