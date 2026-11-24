import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

/// The Undo notice of an approved payment, against a real store: a rule of EUR 100 that is due on the fixture day.
@MainActor
struct NativeApprovalUndoNoticeTests {
    private func instant(_ fixture: NativePlanningSubmissionFixture, _ offset: Int) -> Date {
        fixture.instant.addingTimeInterval(TimeInterval(offset * 60))
    }

    private func stamp(_ fixture: NativePlanningSubmissionFixture, offset: Int) -> NativeOccurrenceStamp {
        .init(operationID: UUID(), deviceID: fixture.device, instant: instant(fixture, offset))
    }

    private func payments(_ fixture: NativePlanningSubmissionFixture) throws -> [NativeOccurrence] {
        try NativeOccurrenceAgenda.occurrences(
            in: #require(fixture.session.book),
            window: .init(start: fixture.day, end: fixture.day.adding(days: 45)), asOf: fixture.day)
    }

    private func liveRecords(_ book: LedgerBook?) -> Int {
        book?.events.filter { $0.metadata.state.hasFinancialEffect }.count ?? 0
    }

    /// Saves the rule, approves its first payment, and posts the notice of that approval.
    private func approved(_ fixture: NativePlanningSubmissionFixture) async throws -> NativeRecordUndoNotice {
        let start = try #require(fixture.session.financialRead)
        let unit = try #require(start.ledger.units.first)
        let input = try NativeRepeatingPaymentInput(
            spaceID: fixture.session.spaceID, name: "Rent", amount: Money("100", currency: .eur), isEstimate: false,
            account: .init(spaceID: fixture.session.spaceID, id: unit.id), category: nil, note: nil,
            schedule: .monthly(every: 1, day: fixture.day.day), missingDay: .lastValidDay, start: fixture.day,
            timeZoneIdentifier: "UTC")
        let model = NativeOccurrenceSubmission(ledger: fixture.session)
        #expect(
            await model.submit(
                try NativeOccurrenceCommands.save(input, read: start, stamp: stamp(fixture, offset: 1)),
                at: instant(fixture, 1)))
        let read = try #require(fixture.session.financialRead)
        let prepared = try NativeOccurrenceCommands.approve(
            try #require(try payments(fixture).first), read: read, stamp: stamp(fixture, offset: 2))
        #expect(await model.submit(prepared, at: instant(fixture, 2)))
        #expect(try payments(fixture).first?.status == .approved)
        let notice = NativeRecordUndoNotice()
        notice.postApproval(
            try NativeOccurrenceApproval.receipt(
                of: prepared, before: read.ledger, after: try #require(fixture.session.financialRead)))
        #expect(notice.message == .paymentApproved && notice.canUndo && notice.canClose)
        return notice
    }

    @Test func undoReturnsThePendingPaymentAndClosesTheNotice() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let notice = try await approved(fixture)
        // The notice text is announced one time, also when two banners show it.
        #expect(notice.claimAnnouncement())
        #expect(!notice.claimAnnouncement())

        await notice.runUndo(ledger: fixture.session, at: instant(fixture, 3))
        #expect(notice.message == nil && !notice.canUndo)
        #expect(liveRecords(fixture.session.book) == 0)
        #expect(try payments(fixture).first?.status == .planned)
        let stored = try await fixture.repository.read(spaceID: fixture.session.spaceID)
        #expect(liveRecords(stored.ledger) == 0)
        #expect(stored.ledger.planning.repeatingPayments.first?.occurrences.isEmpty == true)
        let balance = try stored.ledger.balance(
            for: .init(spaceID: fixture.session.spaceID, id: try #require(stored.ledger.units.first).id),
            asOf: fixture.day)
        #expect(balance.basis == .anchored(try Money("500", currency: .eur)))
    }

    @Test func failedSaveKeepsTheRecordAndTheApprovedPayment() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let notice = try await approved(fixture)

        fixture.fault.enabled.withLock { $0 = true }
        await notice.runUndo(ledger: fixture.session, at: instant(fixture, 3))
        #expect(notice.message == .couldNotSave && notice.canRetry && !notice.canUndo)
        #expect(liveRecords(fixture.session.book) == 1)
        #expect(try payments(fixture).first?.status == .approved)
        let stored = try await fixture.repository.read(spaceID: fixture.session.spaceID)
        #expect(liveRecords(stored.ledger) == 1)
        #expect(stored.ledger.planning.repeatingPayments.first?.occurrences.count == 1)

        // Retry sends the same command, and it applies once.
        fixture.fault.enabled.withLock { $0 = false }
        await notice.runUndo(ledger: fixture.session, at: instant(fixture, 4))
        #expect(notice.message == nil)
        #expect(liveRecords(fixture.session.book) == 0)
        #expect(try payments(fixture).first?.status == .planned)
    }

    @Test func changedPlanReportsThatThePaymentChangedAndChangesNothing() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let notice = try await approved(fixture)
        let read = try #require(fixture.session.financialRead)
        let next = try #require(try payments(fixture).last)
        let skip = try NativeOccurrenceCommands.skip(next, read: read, stamp: stamp(fixture, offset: 3))
        #expect(await fixture.session.commit(skip.command, expectedBasis: skip.expectedBasis, at: instant(fixture, 3)))

        await notice.runUndo(ledger: fixture.session, at: instant(fixture, 4))
        #expect(notice.message == .paymentChanged && !notice.canUndo && !notice.canRetry && notice.canClose)
        #expect(liveRecords(fixture.session.book) == 1)
        #expect(try payments(fixture).first?.status == .approved)
        // The refusal is a new text, so VoiceOver hears it.
        #expect(notice.claimAnnouncement())
        notice.clear()
        #expect(notice.message == nil)
    }

    @Test func changedRecordReportsThatThePaymentChanged() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let notice = try await approved(fixture)
        let read = try #require(fixture.session.financialRead)
        let record = try #require(read.ledger.events.first)
        var input = NativeRecordMetadataInput(
            original: record,
            component: .init(spaceID: fixture.session.spaceID, id: try #require(record.components.first).id))
        input.note = "Changed"
        let edit = try NativeRecordMetadataPreparation.prepare(
            input, book: read.ledger, deviceID: fixture.device, at: instant(fixture, 3))
        #expect(await fixture.session.commit(edit, expectedBasis: read.basis, at: instant(fixture, 3)))

        await notice.runUndo(ledger: fixture.session, at: instant(fixture, 4))
        #expect(notice.message == .paymentChanged && !notice.canUndo)
        #expect(fixture.session.book?.events.first?.content.note == "Changed")
        #expect(try payments(fixture).first?.status == .approved)
    }
}
