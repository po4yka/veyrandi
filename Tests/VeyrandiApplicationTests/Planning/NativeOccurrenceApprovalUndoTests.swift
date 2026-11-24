import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// A rule of EUR 40 on day 1 from 1 Oct 2026, paid from the source account of EUR 500.
struct NativeOccurrenceApprovalUndoTests {
    private struct Context {
        let fixture: NativeEntryFixture
        let plan: EntityID<RepeatingPayment>
        var book: LedgerBook
        var clock: Date

        init() throws {
            fixture = try NativeEntryFixture()
            clock = fixture.instant
            book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: clock).book
            let input = try NativeRepeatingPaymentInput(
                spaceID: fixture.space, name: "Rent", amount: Money("40", currency: .eur), isEstimate: false,
                account: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), category: nil, note: nil,
                schedule: .monthly(every: 1, day: 1), missingDay: .lastValidDay,
                start: FinancialDate(year: 2026, month: 10, day: 1), timeZoneIdentifier: "UTC")
            plan = input.id
            try apply(NativeOccurrenceCommands.save(input, read: fixture.read(book), stamp: stamp()).command)
        }

        var read: FinancialEngineRead { get throws { try fixture.read(book) } }

        /// Each command gets a later instant and a new operation.
        mutating func stamp() -> NativeOccurrenceStamp {
            clock = clock.addingTimeInterval(60)
            return .init(operationID: UUID(), deviceID: fixture.device, instant: clock)
        }

        mutating func apply(_ command: LedgerCommand) throws {
            book = try book.applying(command, at: clock).book
        }

        func day(_ month: Int, _ day: Int) throws -> FinancialDate {
            try FinancialDate(year: 2026, month: month, day: day)
        }

        func payment(_ month: Int = 10) throws -> NativeOccurrence {
            try #require(
                try NativeOccurrenceAgenda.occurrence(plan: plan, slot: day(month, 1), in: book, asOf: day(10, 1)))
        }

        func balance() throws -> BalanceBasis {
            try book.balance(for: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), asOf: day(10, 31)).basis
        }

        var liveRecords: [LedgerEvent] { book.events.filter { $0.metadata.state.hasFinancialEffect } }

        /// Approves the October payment and returns the receipt of that save.
        mutating func approve() throws -> NativeOccurrenceApproval {
            let before = book
            let prepared = try NativeOccurrenceCommands.approve(payment(), read: read, stamp: stamp())
            try apply(prepared.command)
            return try NativeOccurrenceApproval.receipt(of: prepared, before: before, after: read)
        }

        mutating func undo(_ approval: NativeOccurrenceApproval) throws {
            try apply(NativeOccurrenceCommands.undoApproval(approval, read: read, stamp: stamp()).command)
        }
    }

    @Test func undoRemovesTheRecordAndThePaymentIsPendingAgain() throws {
        var context = try Context()
        let pending = try context.payment()
        let opening = try context.balance()
        let approval = try context.approve()
        #expect(try context.payment().status == .approved)
        #expect(try context.balance() == .anchored(try Money("460", currency: .eur)))

        try context.undo(approval)
        #expect(context.liveRecords.isEmpty)
        #expect(try context.balance() == opening)
        #expect(try context.payment() == pending)
        // The record is in Trash, as after a record removal, and the receipt applies once.
        #expect(context.book.trash.flatMap(\.priorEvents).map(\.id) == [approval.record])
        #expect(throws: NativeOccurrenceCommands.ApprovalUndoRefusal.changed) {
            try NativeOccurrenceCommands.undoApproval(approval, read: context.read, stamp: context.stamp())
        }
    }

    @Test func slotWithNoStoredEntryReadsAsGeneratedAfterUndo() throws {
        var context = try Context()
        let stored = { (book: LedgerBook) in book.planning.repeatingPayments.first?.occurrences ?? [] }
        #expect(stored(context.book).isEmpty)
        let approval = try context.approve()
        #expect(approval.previous == nil)
        try context.undo(approval)
        // No stored entry stays, so the calendar generates the slot as it did before the approval.
        #expect(stored(context.book).isEmpty)
        let rows = try NativeOccurrenceAgenda.occurrences(
            in: context.book, window: .init(start: context.day(10, 1), end: context.day(11, 30)),
            asOf: context.day(10, 1))
        #expect(rows.map(\.status) == [.planned, .planned])
        #expect(rows.allSatisfy { $0.payments.isEmpty })

        // The payment can be approved again, and that approval has its own Undo.
        let again = try context.approve()
        #expect(again.previous == nil)
        #expect(context.liveRecords.count == 1)
        try context.undo(again)
        #expect(context.liveRecords.isEmpty)
        #expect(try context.payment().status == .planned)
    }

    /// A plan update alone cannot drop a stored entry: not one with an obligation, and not one with a live record.
    @Test(arguments: [true, false])
    func ledgerStillKeepsAnEntryThatIsInUse(approved: Bool) throws {
        var context = try Context()
        if approved {
            _ = try context.approve()
        } else {
            let part = try NativeOccurrenceCommands.record(
                context.payment(), amount: Money("10", currency: .eur), on: context.day(10, 1), read: context.read,
                stamp: context.stamp())
            try context.apply(part.command)
        }
        let plan = try #require(context.book.planning.repeatingPayments.first)
        #expect(plan.occurrences.count == 1)
        let without = try RepeatingPaymentPlan(
            payment: plan.payment, rule: plan.rule, terms: plan.terms, overrides: plan.overrides,
            obligations: plan.obligations, coverage: plan.coverage)
        let command = try context.fixture.command(
            "drop", [.repeatingPayment(without)],
            identity: .init(
                payloadDigest: "drop",
                expectedRevisions: [
                    .init(
                        target: .repeatingPayment(.init(spaceID: context.fixture.space, id: plan.payment.id)),
                        revision: plan.payment.metadata.revision)
                ]))
        #expect(throws: DomainValidationError.invalidState("retained repeating payment identities")) {
            try context.book.applying(command, at: context.stamp().instant)
        }
    }

    @Test func slotWithAnEarlierEntryGetsThatEntryBack() throws {
        var context = try Context()
        let first = try context.approve()
        let record = try #require(context.book.events.first { $0.id == first.record })
        try context.apply(
            NativeRecordActions.trash(
                [.init(spaceID: context.fixture.space, id: record.id)], book: context.book,
                deviceID: context.fixture.device, operationID: UUID(), at: context.stamp().instant))
        let earlier = try #require(context.book.planning.repeatingPayments.first?.occurrences.first)

        let second = try context.approve()
        #expect(second.previous == earlier)
        try context.undo(second)
        let entry = try #require(context.book.planning.repeatingPayments.first?.occurrences.first)
        #expect(entry.id == earlier.id && entry.outcome == earlier.outcome)
        #expect(context.liveRecords.isEmpty)
        #expect(try context.payment().status == .planned)
    }

    @Test func changedRecordRefusesUndoAndChangesNothing() throws {
        var context = try Context()
        let approval = try context.approve()
        let record = try #require(context.book.events.first { $0.id == approval.record })
        var input = NativeRecordMetadataInput(
            original: record,
            component: .init(spaceID: context.fixture.space, id: try #require(record.components.first).id))
        input.note = "Changed"
        let instant = context.stamp().instant
        try context.apply(
            NativeRecordMetadataPreparation.prepare(
                input, book: context.book, deviceID: context.fixture.device, at: instant))

        #expect(throws: NativeOccurrenceCommands.ApprovalUndoRefusal.changed) {
            try NativeOccurrenceCommands.undoApproval(approval, read: context.read, stamp: context.stamp())
        }
        #expect(context.liveRecords.map(\.id) == [approval.record])
        #expect(try context.payment().status == .approved)
    }

    @Test func receiptRefusesAStateThatTheApproveDidNotSave() throws {
        var context = try Context()
        let before = context.book
        let prepared = try NativeOccurrenceCommands.approve(
            context.payment(), read: context.read, stamp: context.stamp())
        // Not saved yet.
        #expect(throws: NativeOccurrenceCommands.ApprovalUndoRefusal.changed) {
            try NativeOccurrenceApproval.receipt(of: prepared, before: before, after: context.read)
        }
        try context.apply(prepared.command)
        try context.apply(
            NativeOccurrenceCommands.skip(context.payment(11), read: context.read, stamp: context.stamp()).command)
        // Saved, but the plan has a newer change.
        #expect(throws: NativeOccurrenceCommands.ApprovalUndoRefusal.changed) {
            try NativeOccurrenceApproval.receipt(of: prepared, before: before, after: context.read)
        }
    }

    @Test func changedPlanRefusesUndoAndChangesNothing() throws {
        var context = try Context()
        let approval = try context.approve()
        try context.apply(
            NativeOccurrenceCommands.skip(context.payment(11), read: context.read, stamp: context.stamp()).command)

        #expect(throws: NativeOccurrenceCommands.ApprovalUndoRefusal.changed) {
            try NativeOccurrenceCommands.undoApproval(approval, read: context.read, stamp: context.stamp())
        }
        #expect(context.liveRecords.map(\.id) == [approval.record])
        #expect(try context.payment().status == .approved)
    }
}
