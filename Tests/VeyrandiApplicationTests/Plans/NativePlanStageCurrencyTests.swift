import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativePlanStageCurrencyTests {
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

struct NativePlanDepositLinkTests {
    let fixture: NativeRecordFixture
    let deposit: LedgerEvent
    let expense: LedgerEvent
    let returned: LedgerEvent
    let retained: LedgerEvent
    let ledger: LedgerBook
    let stage: NativePlanStage
    let plan: NativePlan

    init() throws {
        let source = try NativeRecordFixture()
        fixture = source
        deposit = try source.event(.depositExposure, "600")
        expense = try source.event(.expense, "600")
        var book = try source.book([deposit, expense])
        for (kind, amount) in [(NativeDepositSettlementKind.returned, "100"), (.retained, "200")] {
            let command = try NativeDeposit.prepare(
                kind, of: deposit, amount: source.eur(amount), on: source.day, book: book,
                stamp: (source.device, source.later), operationID: UUID())
            book = try book.applying(command, at: source.later).book
        }
        ledger = book
        returned = try #require(book.events.first { $0.components.first?.purpose == .depositReturn })
        retained = try #require(book.events.first { $0.components.first?.purpose == .retainedDeposit })
        stage = NativePlanStage(name: "Deposit", kind: .deposit, amount: try source.eur("600"), refundable: true)
        plan = NativePlan(
            name: "Trip", kind: .relocation, status: .active, stages: [stage],
            createdAt: source.base.instant, updatedAt: source.base.instant)
    }

    func link(_ event: LedgerEvent, _ amount: String, _ role: NativePlanPaymentRole, to plan: NativePlan) throws
        -> NativePlan
    {
        try NativePlanRecords.link(
            .init(event, amount: fixture.eur(amount), stage: stage.id, role: role), plan: plan, plans: [plan],
            read: fixture.base.read(ledger),
            context: .init(cutoff: fixture.day, timeZoneIdentifier: "UTC", deviceID: fixture.device, at: fixture.later)
        ).plan
    }

    @Test func planEntryRecordsARefundablePaymentAsADeposit() throws {
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        let payment = NativeEntryPlanPayment(plan: plan.id, stage: stage.id, refundable: true)
        draft.planPayment = payment
        draft.source = .init(spaceID: fixture.space, id: fixture.base.sourceUnit.id)
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: fixture.eur("100")), read: fixture.base.read(ledger),
            deviceID: fixture.device, instant: fixture.later)
        let accepted = try ledger.applying(prepared.command, at: fixture.later).book
        let saved = try #require(accepted.events.first { $0.id == draft.eventID })
        #expect(saved.components.map(\.purpose) == [.depositExposure])
        let link = try NativePlanRecords.linkNewRecord(
            saved.id, payment: payment, plans: [plan], read: fixture.base.read(accepted),
            context: .init(cutoff: fixture.day, timeZoneIdentifier: "UTC", deviceID: fixture.device, at: fixture.later))
        #expect(link.plan.payments.map(\.event) == [saved.id])
    }

    @Test func depositOutcomesRequireTheirOwnLedgerEvidenceAndRemainingShare() throws {
        var linked = try link(deposit, "400", .payment, to: plan)
        var life = NativeLifeBook()
        life.plans = [linked]
        let candidates = NativePlanRecords.candidates(
            plan: linked, book: life, read: ledger, stage: stage.id, role: .depositReturned, today: fixture.day)
        #expect(candidates.map(\.event) == [returned.id])
        #expect(throws: DomainValidationError.invalidValue("plan payment component")) {
            try link(expense, "100", .depositReturned, to: linked)
        }
        #expect(throws: DomainValidationError.invalidValue("plan payment component")) {
            try link(returned, "100", .depositRetained, to: linked)
        }
        #expect(throws: DomainValidationError.outOfRange("plan actual allocation")) {
            try link(returned, "1", .depositReturned, to: plan)
        }
        linked = try link(returned, "90", .depositReturned, to: linked)
        #expect(throws: DomainValidationError.outOfRange("plan actual allocation")) {
            try link(returned, "11", .depositReturned, to: linked)
        }
        linked = try link(retained, "200", .depositRetained, to: linked)
        let result = try NativePlanAnalysis.evaluate(
            linked, read: fixture.base.read(ledger), cutoff: fixture.day, rates: [], reporting: .eur)
        #expect(try result.exposure == fixture.eur("110"))
    }
}
