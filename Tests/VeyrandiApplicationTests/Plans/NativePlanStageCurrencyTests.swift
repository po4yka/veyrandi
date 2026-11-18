import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// A payment link and its stage share one currency, so paid and due amounts are never compared across currencies.
struct NativePlanStageCurrencyTests {
    /// The candidate list offers the expense of a record; the link must take its share of the same component.
    @Test func aRecordWithAFeeFirstLinksTheShareOfItsExpense() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let parts = try [("2", ComponentPurpose.fee), ("100", .expense)].map { amount, purpose in
            try EventComponent(metadata: metadata, purpose: purpose, amount: Money(amount, currency: .eur))
        }
        let moves = try parts.map { part in
            try AccountMovement(
                metadata: metadata, component: .init(spaceID: fixture.space, id: part.id), unit: fixture.sourceUnit,
                amount: part.amount.negated())
        }
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: parts, movements: moves))
        let ledger = try book.applying(fixture.command("fee first", [.event(event)]), at: fixture.instant).book
        #expect(NativeWishlist.confirmed(event.id, read: ledger, today: fixture.day)?.amount == parts[1].amount)
        let plan = NativePlan(
            name: "Move", kind: .relocation, status: .active, createdAt: fixture.instant, updatedAt: fixture.instant)
        let linked = try NativePlanRecords.planWithLink(
            .init(event, amount: parts[1].amount, stage: nil, role: .payment), plan: plan, plans: [plan],
            read: fixture.read(ledger), instant: fixture.instant)
        #expect(linked.payments.map(\.component) == [parts[1].id])
    }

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
