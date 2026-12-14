import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@MainActor
struct NativeSyncSessionStateTests {
    private let records: NativeSyncRecords
    private let cloud = NativeSyncTestCloud()

    init() throws { records = try NativeSyncRecords() }

    private func device(empty: Bool = false) async throws -> NativeSyncSessionDevice {
        let device = try NativeSyncSessionDevice(space: records.space, cloud: cloud, state: nil)
        if !empty { try await device.device.commit(records.setup, at: records.start) }
        await device.books.load()
        return device
    }

    @Test func removedDeviceShowsThatSyncStoppedAndKeepsItsRecords() async throws {
        let phone = try await device()
        defer { phone.remove() }
        let owner = NativeSyncSession(engine: phone.device.engine, ledger: phone.books) { _ in nil }
        await owner.enable()
        let kit = try #require(owner.revealedKit)
        let tablet = try await device(empty: true)
        defer { tablet.remove() }
        let session = NativeSyncSession(engine: tablet.device.engine, ledger: tablet.books) { _ in nil }
        #expect(await session.join(text: kit.text))
        #expect(session.status.enabled)
        await owner.sync()
        let tabletID = try await tablet.device.recordID()
        let held = try await tablet.device.book().events.count
        _ = try await phone.device.engine.startRemoval()
        _ = try await phone.device.engine.makeRemoval(removing: [tabletID], grants: true)
        _ = try await phone.device.engine.completeRemoval()
        await owner.sync()
        #expect(owner.failure == nil && !owner.busy)
        #expect(!owner.status.devices.contains { $0.id == tabletID })
        await session.sync()
        #expect(session.failure == .stopStored)
        #expect(NativeSyncBanner(status: session.status, failure: session.failure) == .stopped)
        #expect(try await tablet.device.book().events.count == held)
    }

    @Test func unreadableConflictPreservesTheLedgerAndReportsTheFailure() async throws {
        let conflict = NativeSyncConflict(operationID: UUID(), origin: .thisDevice, committedAt: records.start)
        for (error, previewFailure, selectionFailure): (any Error, NativeSyncError?, NativeSyncError?) in [
            (NativeSyncError.accountUnavailable, .accountUnavailable, .accountUnavailable),
            (CocoaError(.fileReadCorruptFile), .damaged, .transport),
            (CancellationError(), nil, nil),
        ] {
            let phone = try NativeSyncSessionDevice(
                space: records.space, cloud: cloud, state: NativeSyncFailingState(error: error))
            defer { phone.remove() }
            try await phone.device.commit(records.setup, at: records.start)
            await phone.books.load()
            let original = phone.books.book
            #expect(await phone.session.versions(of: conflict) == nil)
            #expect(phone.session.failure == previewFailure)
            let command = try #require(
                try await phone.device.ledger.syncCommands(spaceID: records.space).first?.command)
            let review = try await phone.device.ledger.versions(of: command, spaceID: records.space)
            #expect(review.status == .unsupported)
            #expect(await phone.session.keepRejected(review) == false)
            #expect(phone.session.failure == selectionFailure)
            #expect(!phone.session.busy && phone.books.book == original)
            #expect(try await phone.device.book() == original)
        }
    }

    @Test func turnOffDuringASyncTurnsSyncOff() async throws {
        let phone = try await device()
        defer { phone.remove() }
        await phone.session.enable()
        #expect(phone.session.status.enabled)
        await phone.cloud.gate.close()
        let running = Task { await phone.session.sync() }
        await phone.cloud.gate.arrival()
        #expect(phone.session.busy)
        await phone.session.disable()
        #expect(phone.session.status == .off)
        await phone.cloud.gate.open()
        await running.value
        #expect(!phone.session.busy)
        #expect(phone.session.status == .off)
        #expect(phone.session.failure == nil)
        #expect(try await phone.engine.recoveryKit() == nil)
    }
}

extension NativeSyncSessionStateTests {
    @Test(arguments: [false, true])
    func anEntryInterruptedBeforeReviewCanBeEditedOrDiscarded(discard: Bool) async throws {
        let phone = try await device()
        defer { phone.remove() }
        let read = try #require(phone.books.financialRead)
        let amounts = try NativeEntryAmounts(amount: Money("25", currency: .eur))
        var draft = NativeEntryDraft(spaceID: records.space, date: records.day)
        draft.source = .init(spaceID: records.space, id: records.unit.id)
        draft.amountText = "25"
        draft.prepared = try NativeEntryPreparation.prepare(
            draft, amounts: amounts, read: read, deviceID: phone.device.deviceID,
            instant: records.start.addingTimeInterval(1))
        try await phone.books.saveDraft(draft)
        try await phone.device.commit([.event(records.expense("3"))], at: records.start.addingTimeInterval(2))

        let reopened = try NativeSyncSessionDevice.books(for: phone.device)
        let entry = NativeEntrySession(ledger: reopened)
        #expect(await entry.resumeSavedDraft(id: draft.id))
        await entry.save(amounts: nil)
        #expect(!entry.saved && entry.failure == .changedSource)
        if discard {
            #expect(await entry.discard())
            #expect(entry.draft == nil)
        } else {
            await entry.reviewAgain()
            let next = try #require(entry.draft)
            #expect(next.prepared == nil && next.amountText == draft.amountText)
            #expect(next.operationID != draft.operationID && next.eventID == draft.eventID)
            await entry.change { $0.note = "Reviewed" }
            await entry.save(amounts: amounts)
            #expect(entry.saved && reopened.book?.event(id: draft.eventID)?.content.note == "Reviewed")
        }
        let current = try await phone.device.book()
        #expect(current.receipt(for: draft.operationID) == nil)
        #expect(current.events.count == (discard ? 1 : 2))
        #expect(try await reopened.entryDrafts().isEmpty)
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: phone.device.directory.appending(path: "reviews.sqlite"), spaceID: records.space)
        let executor = SwiftDataReviewedCommandExecutor(ledger: phone.device.ledger, reviews: reviews)
        let cancelled = try await executor.cancelledCommands(spaceID: records.space)
        #expect(cancelled.map(\.operationID) == [draft.operationID])
    }

    @Test func anEntryDoesNotUseTheSameCommandInAnotherStoreAsItsReceipt() async throws {
        let first = try await device()
        defer { first.remove() }
        let second = try await device()
        defer { second.remove() }
        let read = try #require(first.books.financialRead)
        var draft = NativeEntryDraft(spaceID: records.space, date: records.day)
        draft.source = .init(spaceID: records.space, id: records.unit.id)
        let instant = records.start.addingTimeInterval(1)
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("25", currency: .eur)), read: read,
            deviceID: first.device.deviceID, instant: instant)
        draft.prepared = prepared
        let basis = try #require(second.books.financialRead?.basis)
        _ = try await second.device.ledger.commit(prepared.command, expectedBasis: basis, at: instant)
        let entry = NativeEntrySession(ledger: second.books)
        await entry.resume(draft)
        #expect(second.books.book?.accepted(prepared.command) == true)
        #expect(!entry.saved)
        #expect(await entry.discard() == false)
        #expect(entry.failure == .unresolved && entry.draft?.prepared == prepared)
    }
}
