import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger interest audit regressions")
struct LedgerInterestAuditTests {
    @Test("Mixed interest directions fail at event acceptance")
    func mixedInterestDirectionsFail() throws {
        let fixture = try LedgerFixture()
        let other = try AccountUnit(
            metadata: fixture.metadata, account: fixture.unit.account, currency: .eur)
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: .interest, amount: Money("1", currency: .eur))
        let reference = ScopedReference(spaceID: fixture.metadata.spaceID, id: component.id)
        let movements = try [
            AccountMovement(
                metadata: fixture.metadata, component: reference, unit: fixture.unit,
                amount: Money("2", currency: .eur)),
            AccountMovement(
                metadata: fixture.metadata, component: reference, unit: other,
                amount: Money("-1", currency: .eur)),
        ]
        #expect(throws: DomainValidationError.invalidValue("mixed interest direction")) {
            try LedgerEvent(
                metadata: fixture.metadata,
                dates: DateRoles(
                    financialDate: FinancialDate(year: 2026, month: 10, day: 3),
                    recordedAt: Date(timeIntervalSince1970: 0)),
                content: .init(components: [component], movements: movements))
        }
    }
}
