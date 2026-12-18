import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct NativeRecordUndoNoticeTests {
    private func savedRecord() async throws -> (NativeEntrySession, EntryTestRepository, LedgerEvent) {
        let (entry, repository, _) = try await NativeEntrySessionTests().harness()
        await entry.save(amounts: .init(amount: try Money("12.50", currency: .eur)))
        #expect(entry.saved)
        let event = try #require(entry.ledger.book?.events.first { $0.id == entry.draft?.eventID })
        return (entry, repository, event)
    }

    private func trash(_ event: LedgerEvent, _ ledger: NativeLedgerSession) async throws {
        let read = try #require(ledger.financialRead)
        let command = try NativeRecordActions.trash(
            [.init(spaceID: ledger.spaceID, id: event.id)], book: read.ledger, deviceID: ledger.deviceID,
            operationID: UUID(), at: Date())
        #expect(await ledger.commit(command, expectedBasis: read.basis, at: Date()))
    }

    @Test func undoAfterSaveRemovesTheSavedRecord() async throws {
        let (entry, repository, event) = try await savedRecord()
        let notice = NativeRecordUndoNotice()
        notice.postSave(event.id, ledger: entry.ledger)
        #expect(notice.message == .recordSaved && notice.canUndo && notice.savedRecord == event.id)
        await notice.runUndo(ledger: entry.ledger)
        #expect(notice.message == .saveUndone && !notice.canUndo && notice.savedRecord == nil)
        #expect(await repository.book.events.first { $0.id == event.id }?.metadata.state.isActive == false)
    }

    @Test func undoAfterTrashRestoresTheRecordOnce() async throws {
        let (entry, repository, event) = try await savedRecord()
        try await trash(event, entry.ledger)
        let notice = NativeRecordUndoNotice()
        notice.postTrash([event.id], ledger: entry.ledger)
        #expect(notice.message == .movedToTrash && notice.canUndo)
        await notice.runUndo(ledger: entry.ledger)
        #expect(notice.message == .restored && !notice.canUndo)
        #expect(await repository.book.events.first { $0.id == event.id }?.metadata.state.isActive == true)
        await notice.runUndo(ledger: entry.ledger)
        let restores = await repository.commands.filter {
            $0.operations.contains { if case .restore = $0 { true } else { false } }
        }
        #expect(restores.count == 1)
    }

    @Test func failedUndoKeepsTheNoticeAndRetrySendsTheSameCommand() async throws {
        let (entry, repository, event) = try await savedRecord()
        try await trash(event, entry.ledger)
        let notice = NativeRecordUndoNotice()
        notice.postTrash([event.id], ledger: entry.ledger)
        await repository.rejectOriginalSave(true)
        await notice.runUndo(ledger: entry.ledger)
        #expect(notice.message == .couldNotSave && notice.canRetry)
        let failed = try #require(await repository.commands.last)
        await repository.rejectOriginalSave(false)
        await entry.ledger.load()
        await notice.runUndo(ledger: entry.ledger)
        #expect(notice.message == .restored)
        #expect(await repository.commands.last?.identity.operationID == failed.identity.operationID)
    }

    @Test func dismissedNoticeOfAFailedUndoLeavesNoUnfinishedChange() async throws {
        let (entry, repository, event) = try await savedRecord()
        try await trash(event, entry.ledger)
        let notice = NativeRecordUndoNotice()
        notice.postTrash([event.id], ledger: entry.ledger)
        await repository.rejectOriginalSave(true)
        await notice.runUndo(ledger: entry.ledger)
        #expect(notice.message == .couldNotSave && entry.ledger.pendingReviews.count == 1)
        notice.clear()
        await until { entry.ledger.pendingReviews.isEmpty }
        #expect(notice.message == nil && entry.ledger.pendingReviews.isEmpty)
    }

    @Test func unknownOutcomeCannotBeDismissedOrReplaced() async throws {
        let (entry, repository, event) = try await savedRecord()
        try await trash(event, entry.ledger)
        let notice = NativeRecordUndoNotice()
        notice.postTrash([event.id], ledger: entry.ledger)
        await repository.setFailures(acknowledgement: true, read: true)
        await notice.runUndo(ledger: entry.ledger)
        #expect(notice.message == .unknownOutcome && !notice.canClose && notice.canRetry)
        notice.clear()
        notice.postTrash([event.id], ledger: entry.ledger)
        #expect(notice.message == .unknownOutcome)
        await repository.setFailures(acknowledgement: false, read: false)
        await entry.ledger.load()
        await notice.runUndo(ledger: entry.ledger)
        #expect(notice.message == .restored)
        #expect(await repository.book.events.first { $0.id == event.id }?.metadata.state.isActive == true)
    }

    @Test func undoOfAnEditRestoresTheNoteAndARestoredRecordRefusesAnOlderUndo() async throws {
        let (entry, _, event) = try await savedRecord()
        let read = try #require(entry.ledger.financialRead)
        var input = NativeRecordMetadataInput(
            original: event,
            component: .init(spaceID: entry.ledger.spaceID, id: try #require(event.components.first).id))
        input.note = "Changed"
        let command = try NativeRecordMetadataPreparation.prepare(
            input, book: read.ledger, deviceID: entry.ledger.deviceID, at: Date())
        #expect(await entry.ledger.commit(command, expectedBasis: read.basis, at: Date()))
        let notice = NativeRecordUndoNotice()
        notice.postEdit(prior: event, ledger: entry.ledger)
        #expect(notice.message == .recordUpdated)
        await notice.runUndo(ledger: entry.ledger)
        #expect(notice.message == .restored)
        #expect(entry.ledger.book?.events.first { $0.id == event.id }?.content.note == event.content.note)

        let stale = NativeRecordUndoNotice()
        stale.postEdit(prior: event, ledger: entry.ledger)
        let current = try #require(entry.ledger.book?.events.first { $0.id == event.id })
        try await trash(current, entry.ledger)
        await stale.runUndo(ledger: entry.ledger)
        #expect(stale.message == .reviewChanged && !stale.canUndo)
    }

    @Test func duplicateOpensAnUnsavedCopyDatedTodayWithNewIdentity() async throws {
        let (entry, repository, event) = try await savedRecord()
        let before = await repository.commands.count
        let day = try FinancialDate(year: 2030, month: 1, day: 2)
        await entry.duplicate(event, date: day, locale: .init(identifier: "en_US"))
        let copy = try #require(entry.draft)
        #expect(copy.eventID != event.id && copy.original == nil && copy.date == day)
        #expect(copy.amountText == "12.50" && copy.source == event.movements.first?.accountUnit)
        #expect(await repository.commands.count == before, "Nothing is saved until the person saves.")
    }
}

@MainActor
struct NativeApprovalUndoNoticeStringsTests {
    @Test(
        arguments: [
            (NativeRecordUndoNotice.Message.paymentApproved, "Платёж подтверждён"),
            (.incomeApproved, "Доход подтверждён"),
            (.paymentChanged, "Платёж изменился. Ничего не отменено."),
        ]
    )
    func noticeTextResolvesInBothLanguagesWithNoValue(message: NativeRecordUndoNotice.Message, russianText: String) {
        let key = String.LocalizationValue(message.key)
        #expect(Localizer(locale: englishLocale)(key) == message.key)
        #expect(Localizer(locale: russianLocale)(key) == russianText)
        #expect(!message.key.contains("%") && !message.key.contains(where: \.isNumber))
    }
}
