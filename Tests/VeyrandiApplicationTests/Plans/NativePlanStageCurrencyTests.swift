import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// A payment link and its stage share one currency, so paid and due amounts are never compared across currencies.
struct NativePlanStageCurrencyTests {
    @Test func aPaymentLinkToAStageInAnotherCurrencyIsRefused() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let part = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("100", currency: .eur))
        let move = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: part.id), unit: fixture.sourceUnit,
            amount: Money("-100", currency: .eur))
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: [part], movements: [move]))
        let ledger = try book.applying(fixture.command("expense", [.event(event)]), at: fixture.instant).book
        let stage = NativePlanStage(name: "Deposit", amount: try Money("100", currency: .usd), refundable: true)
        let plan = NativePlan(
            name: "Move", kind: .relocation, status: .active, stages: [stage], createdAt: fixture.instant,
            updatedAt: fixture.instant)
        #expect(throws: DomainValidationError.currencyMismatch) {
            _ = try NativePlanRecords.planWithLink(
                .init(event, amount: Money("100", currency: .eur), stage: stage.id, role: .payment), plan: plan,
                plans: [plan], read: fixture.read(ledger), instant: fixture.instant)
        }
    }
}
