import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiPersistence
import VeyrandiUI

@testable import VeyrandiIntegrations

struct NativeSyncEngineTests {
    private let records: NativeSyncRecords
    private let cloud = NativeSyncTestCloud()

    init() throws { records = try NativeSyncRecords() }

    private func pair() async throws -> (NativeSyncTestDevice, NativeSyncTestDevice, NativeSyncRecoveryKit) {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        try await first.commit(records.setup, at: records.start)
        try await first.commit([.event(try records.expense("12.50"))], at: records.start.addingTimeInterval(1))
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        try await second.engine.join(kit)
        _ = try await second.engine.sync()
        return (first, second, kit)
    }

    @Test func joinedDeviceRebuildsTheSameBookFromCiphertextOnly() async throws {
        let (first, second, _) = try await pair()
        defer { first.remove(); second.remove() }
        let source = try await first.book()
        let copy = try await second.book()
        #expect(copy.events == source.events)
        #expect(copy.accounts == source.accounts)
        #expect(copy.openings == source.openings)
        #expect(await cloud.count == 2)
        let status = try await first.engine.status()
        #expect(status.waitingCommands == 0)
        #expect(status.waitingEvents.isEmpty)
    }

    @Test func cloudRecordsHoldNoReadableContent() async throws {
        let (first, second, _) = try await pair()
        defer { first.remove(); second.remove() }
        let fetched = try await cloud.fetch(spaceID: records.space, after: nil).envelopes
        for envelope in fetched {
            #expect(envelope.sealed.range(of: Data("Synthetic account".utf8)) == nil)
            #expect(envelope.sealed.range(of: Data("12.5".utf8)) == nil)
        }
    }

    @Test func waitingMarkerShowsLocalChangesUntilICloudAcknowledgesThem() async throws {
        let (first, second, _) = try await pair()
        defer { first.remove(); second.remove() }
        let event = try records.expense("3")
        try await first.commit([.event(event)], at: records.start.addingTimeInterval(5))
        let waiting = try await first.engine.status()
        #expect(waiting.waitingEvents == [event.id.rawValue])
        #expect(waiting.waitingCommands == 1)
        let synced = try await first.engine.sync()
        #expect(synced.waitingEvents.isEmpty)
        _ = try await second.engine.sync()
        #expect(try await second.book().events.contains { $0.id == event.id })
    }

    @Test func wrongKitOtherBookAndSecondEnableChangeNothing() async throws {
        let (first, second, kit) = try await pair()
        defer { first.remove(); second.remove() }
        let third = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { third.remove() }
        let wrong = try CryptoKitSyncCrypto().newRecoveryKit(spaceID: records.space)
        await #expect(throws: NativeSyncError.wrongRecoveryKit) { try await third.engine.join(wrong) }
        let other = try NativeSyncRecoveryKit(spaceID: SpaceID(), code: kit.code)
        await #expect(throws: NativeSyncError.otherBook) { try await third.engine.join(other) }
        await #expect(throws: NativeSyncError.alreadyEnabled) { _ = try await third.engine.enable() }
        #expect(try await third.engine.status() == .off)
        #expect(try NativeSyncRecoveryKit(text: kit.text) == kit)
    }

    @Test func offlineEditsConvergeAndTheLaterOneIsAVisibleConflict() async throws {
        let (first, second, _) = try await pair()
        defer { first.remove(); second.remove() }
        let original = try #require(try await first.book().events.first)
        let (fromFirst, firstExpected) = try records.edit(original, note: "First device")
        let (fromSecond, secondExpected) = try records.edit(original, note: "Second device")
        try await first.commit([.event(fromFirst)], expected: firstExpected, at: records.start.addingTimeInterval(10))
        try await second.commit(
            [.event(fromSecond)], expected: secondExpected, at: records.start.addingTimeInterval(20))
        _ = try await first.engine.sync()
        let secondStatus = try await second.engine.sync()
        let firstStatus = try await first.engine.sync()
        let firstBook = try await first.book()
        let secondBook = try await second.book()
        #expect(firstBook.events == secondBook.events)
        #expect(secondBook.events.first?.content.note == "First device")
        #expect(secondStatus.conflicts.map(\.origin) == [.thisDevice])
        #expect(firstStatus.conflicts.map(\.origin) == [.otherDevice])
        let conflict = try #require(secondStatus.conflicts.first)
        let review = try await second.engine.versions(of: conflict)
        try await second.engine.dismiss(review)
        #expect(try await second.engine.status().conflicts.isEmpty)
    }

    @Test func conflictOriginFollowsWhereTheCommandCameFrom() async throws {
        let (first, second, kit) = try await pair()
        defer { first.remove(); second.remove() }
        let third = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { third.remove() }
        try await third.engine.join(kit)
        _ = try await third.engine.sync()
        let original = try #require(try await first.book().events.first)
        let (late, lateExpected) = try records.edit(original, note: "Later")
        let (early, earlyExpected) = try records.edit(original, note: "Earlier")
        try await first.commit([.event(late)], expected: lateExpected, at: records.start.addingTimeInterval(30))
        _ = try await first.engine.sync()
        _ = try await second.engine.sync()
        try await third.commit([.event(early)], expected: earlyExpected, at: records.start.addingTimeInterval(10))
        _ = try await third.engine.sync()
        let status = try await second.engine.sync()
        #expect(status.conflicts.map(\.origin) == [.otherDevice])
        #expect(try await second.book().events.first?.content.note == "Earlier")
        let conflict = try #require(status.conflicts.first)
        let review = try await second.engine.versions(of: conflict)
        try await second.engine.dismiss(review)
        _ = try await first.engine.sync()
        _ = try await second.engine.sync()
        #expect(try await first.book().events == second.book().events)
        #expect(try await second.engine.status().conflicts.isEmpty)
    }

    @Test func failedTurnOnStaysOffAndCanBeRetried() async throws {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove() }
        try await first.commit(records.setup, at: records.start)
        await cloud.setFailCreate(true)
        await #expect(throws: NativeSyncError.transport) { _ = try await first.engine.enable() }
        #expect(try await first.engine.status() == .off)
        #expect(try await first.engine.recoveryKit() == nil, "No kit shows while sync is off.")
        await cloud.setFailCreate(false)
        let kit = try await first.engine.enable()
        #expect(try await first.engine.recoveryKit() == kit)
        #expect(try await first.engine.enable() == kit)
    }

    @Test func turnOnWhoseReplyIsLostResumesWithTheSameKit() async throws {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove() }
        try await first.commit(records.setup, at: records.start)
        await cloud.setFailCreate(true, landing: true)
        await #expect(throws: NativeSyncError.transport) { _ = try await first.engine.enable() }
        let stored = try #require(await cloud.key)
        await cloud.setFailCreate(false)
        let kit = try await first.engine.enable()
        #expect(await cloud.key == stored)
        #expect(try await first.engine.recoveryKit() == kit)
        #expect(try await first.engine.status() != .off)
    }

    @Test func tamperedRecordIsCountedAndNeverApplied() async throws {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove() }
        try await first.commit(records.setup, at: records.start)
        let kept = try records.expense("1")
        let forged = try records.expense("2")
        try await first.commit([.event(kept)], at: records.start.addingTimeInterval(1))
        let forgedCommand = try await first.commit([.event(forged)], at: records.start.addingTimeInterval(2))
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        try await cloud.tamper(forgedCommand.identity.operationID)
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { second.remove() }
        try await second.engine.join(kit)
        let status = try await second.engine.sync()
        #expect(status.damaged == 1)
        let events = try await second.book().events.map(\.id)
        #expect(events == [kept.id])
    }

    @Test func noAccountStopsSyncWithoutChangingTheBook() async throws {
        let (first, second, _) = try await pair()
        defer { first.remove(); second.remove() }
        await cloud.setAvailable(false)
        let before = try await first.book()
        await #expect(throws: NativeSyncError.accountUnavailable) { _ = try await first.engine.sync() }
        #expect(try await first.book() == before)
    }
}
struct NativeSyncLargeCommandTests {
    @Test func largeCommandBetweenTwoExpensesTransfersIntact() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        let second = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { first.remove(); second.remove() }
        try await first.commit(records.setup, at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        let note = String(repeating: "x", count: 710_000)
        for (index, text) in ["Before", note, "After"].enumerated() {
            try await first.commit(
                [.event(try records.expense("1.00", note: text))],
                at: records.start.addingTimeInterval(Double(index + 1)))
        }
        #expect(try await first.engine.sync().waitingCommands == 0)
        try await second.engine.join(kit)
        let received = try await second.engine.sync()
        #expect(received.damaged == 0 && received.conflicts.isEmpty)
        #expect(try await second.book().events == first.book().events)
        #expect(try await second.book().events.count == 3)
    }
}

extension NativeSyncEngineTests {
    @Test func aRestoredBookBootstrapsItsOwnReplicaAndKey() async throws {
        let source = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { source.remove() }
        try await source.commit(records.setup, at: records.start)
        try await source.commit([.event(records.expense("9"))], at: records.start)
        let original = try await source.book()
        let sourceKit = try await source.engine.enable()
        let restored = try LedgerRestore.rebuild(original, destination: SpaceID())
        let zone = NativeSyncTestCloud()
        let owner = try NativeSyncTestDevice(space: restored.book.spaceID, cloud: zone, restoration: restored)
        let replica = try NativeSyncTestDevice(space: restored.book.spaceID, cloud: zone)
        defer { owner.remove(); replica.remove() }

        let kit = try await owner.engine.enable()
        #expect(kit.spaceID == restored.book.spaceID && kit != sourceKit)
        _ = try await owner.engine.sync()
        await #expect(throws: NativeSyncError.otherBook) { try await replica.engine.join(sourceKit) }
        try await replica.engine.join(kit)
        _ = try await replica.engine.sync()
        #expect(try await replica.book() == restored.book)
        #expect(try await replica.keys.key(spaceID: source.space) == nil)
        let destinationKey = try #require(try await owner.keys.key(spaceID: owner.space))
        #expect(try await source.keys.key(spaceID: source.space) != destinationKey)

        let event = try #require(restored.book.events.first)
        let (edit, _) = try records.edit(event, note: "Only in the restored book")
        try await replica.commit(
            [.event(edit)],
            expected: [
                .init(target: .event(.init(spaceID: replica.space, id: event.id)), revision: event.metadata.revision)
            ], at: records.start.addingTimeInterval(1))
        _ = try await replica.engine.sync()
        _ = try await owner.engine.sync()
        #expect(try await owner.book().events.first?.content.note == "Only in the restored book")
        #expect(try await source.book() == original)
    }
}

struct NativeSyncRelatedTests {
    private let records: NativeSyncRecords
    private let cloud = NativeSyncTestCloud()
    private let storage = NativeRelatedTestStorage()
    private let bytes = Data("Synthetic attachment payload".utf8)
    init() throws { records = try .init() }

    private func device(_ account: String) throws -> NativeSyncTestDevice {
        try NativeSyncTestDevice(space: records.space, cloud: cloud, relatedTransport: transport(account))
    }

    private func transport(_ account: String) -> NativeRelatedTestTransport {
        .init(storage: storage, account: account)
    }

    private func documents(_ device: NativeSyncTestDevice) async throws -> NativeRelatedDocuments {
        try await NativeRelatedDocuments(
            ledger: device.ledger, read: device.ledger.read(spaceID: device.space))
    }

    private func populate(_ device: NativeSyncTestDevice, event: LedgerEvent) async throws -> NativeAttachment {
        let stores = try await documents(device)
        var life = NativeLifeBook.empty
        life.shoppingLists = [.init(name: "Synthetic supplies", currency: .eur, createdAt: records.start)]
        _ = try await stores.life.save(life, expectedRevision: 0)
        var purchases = NativePurchaseBook()
        purchases.settings.smallPurchaseThreshold = try Money("15", currency: .eur)
        purchases.update(.init(event: event.id))
        _ = try await stores.purchases.save(purchases, expectedRevision: .initial)
        let overview = try NativeOverviewState(scope: stores.scope, cashFlowMode: .flow)
        _ = try await stores.overview.save(overview, expectedRevision: .initial)
        return try await stores.attachments.add(
            bytes, contentType: NativeAttachmentContent.pdf,
            to: .event(event.id), at: records.start)
    }

    @Test func personalRecordsStayPrivateAndBookAttachmentsFetchOnlyOnDemand() async throws {
        let owner = try device("owner"), replica = try device("owner"), member = try device("member")
        defer { owner.remove(); replica.remove(); member.remove() }
        let event = try records.expense("5")
        try await owner.commit(records.setup + [.event(event)], at: records.start)
        let attachment = try await populate(owner, event: event)
        let kit = try await owner.engine.enable()
        _ = try await owner.engine.sync()
        try await replica.engine.join(kit)
        _ = try await replica.engine.sync()
        try await member.engine.join(kit)
        _ = try await member.engine.sync()

        let mine = try await documents(replica), theirs = try await documents(member)
        #expect(try await mine.purchases.read().reviews.map(\.event) == [event.id])
        #expect(try await mine.overview.read(scope: mine.scope).cashFlowMode == .flow)
        #expect(try await theirs.purchases.read().settings.smallPurchaseThreshold == nil)
        #expect(try await theirs.overview.read(scope: theirs.scope).cashFlowMode == .overTime)
        #expect(try await theirs.life.read().shoppingLists.map(\.name) == ["Synthetic supplies"])
        #expect(try await theirs.attachments.attachments(for: .event(event.id)) == [attachment])
        let object = transport("member").id(.blob(attachment.id.rawValue), records.space)
        let ciphertext = try #require(await storage.ciphertext(object))
        #expect(ciphertext.range(of: bytes) == nil)
        #expect(await storage.downloadCount(object) == 0)
        let reader = try SwiftDataAttachmentStore(
            storeURL: member.directory.appending(path: NativeLocalBookStore.attachments.rawValue),
            spaceID: member.space,
            downloader: NativeRelatedAttachmentSource(transport: transport("member"), keys: member.keys))
        let ownerRef = NativeAttachmentOwner.event(event.id)
        let metadata = try await reader.archivedAttachments(of: [ownerRef], includingContent: false)
        #expect(metadata.map(\.attachment) == [attachment] && metadata.first?.content == nil)
        #expect(try await reader.archivedAttachments(of: [.event(.init())], includingContent: true).isEmpty)
        #expect(await storage.downloadCount(object) == 0)
        let backup = try await reader.archivedAttachments(of: [ownerRef], includingContent: true)
        #expect(backup.map(\.attachment) == [attachment] && backup.first?.content == bytes)
        #expect(try await reader.content(of: attachment.id) == bytes)
        #expect(await storage.downloadCount(object) == 1)
        try await reader.remove(attachment.id)
        await storage.interruptNextBlobRemoval()
        await #expect(throws: NativeSyncError.transport) { try await member.engine.sync() }
        #expect(await storage.ciphertext(object) != nil)
        _ = try await member.engine.sync()
        _ = try await owner.engine.sync()
        #expect(await storage.ciphertext(object) == nil)
        let original = try await documents(owner)
        #expect(try await original.attachments.attachments(for: .event(event.id)).isEmpty)
    }
}

extension NativeSyncRelatedTests {
    @Test func interruptedRotationCarriesRemoteAttachmentAndPrivateDocuments() async throws {
        let source = NativeRelatedTestTransport(storage: storage, account: "owner", separatesCopies: true)
        let writer = try NativeSyncTestDevice(space: records.space, cloud: cloud, relatedTransport: source)
        let rotating = try NativeSyncTestDevice(space: records.space, cloud: cloud, relatedTransport: source)
        let restored = try NativeSyncTestDevice(space: records.space, cloud: cloud, relatedTransport: source)
        defer { writer.remove(); rotating.remove(); restored.remove() }
        let event = try records.expense("5")
        try await writer.commit(records.setup + [.event(event)], at: records.start)
        let attachment = try await populate(writer, event: event)
        let original = try await writer.engine.enable()
        _ = try await writer.engine.sync()
        try await rotating.engine.join(original)
        _ = try await rotating.engine.sync()
        let rotatingDocs = try await documents(rotating)
        #expect(try await rotatingDocs.attachments.localContent(of: attachment.id) == nil)
        _ = try await rotating.engine.startRemoval()
        let next = try await rotating.engine.makeRemoval(removing: [try await writer.recordID()], grants: false)
        let pending = try #require(try await rotating.engine.pendingRemoval())
        let newSalt = try #require(pending.newSalt)
        let old = NativeRelatedTestTransport(
            storage: storage, account: "owner", separatesCopies: true, salt: pending.oldSalt)
        let originalBlob = old.id(.blob(attachment.id.rawValue), records.space)
        await storage.loseNextLookup(of: originalBlob)
        await storage.refuseNextWrite(.overview)
        await cloud.omitNextCommandAcknowledgement()
        await #expect(throws: NativeSyncError.transport) { _ = try await rotating.engine.completeRemoval() }
        #expect(await cloud.zoneKeyRecord(salt: newSalt, spaceID: records.space) == .noRecord)
        #expect(await cloud.zoneKeyRecord(salt: pending.oldSalt, spaceID: records.space) != .noZone)
        await #expect(throws: NativeAttachmentFailure.storeUnavailable) {
            _ = try await rotating.engine.completeRemoval()
        }
        #expect(await cloud.zoneKeyRecord(salt: newSalt, spaceID: records.space) == .noRecord)
        #expect(await cloud.zoneKeyRecord(salt: pending.oldSalt, spaceID: records.space) != .noZone)
        await #expect(throws: NativeSyncError.transport) { _ = try await rotating.engine.completeRemoval() }
        #expect(await cloud.zoneKeyRecord(salt: newSalt, spaceID: records.space) == .noRecord)
        #expect(await cloud.zoneKeyRecord(salt: pending.oldSalt, spaceID: records.space) != .noZone)
        _ = try await rotating.engine.completeRemoval()
        #expect(await cloud.zoneKeyRecord(salt: pending.oldSalt, spaceID: records.space) == .noZone)

        try await restored.engine.join(next.kit)
        _ = try await restored.engine.sync()
        let restoredDocs = try await documents(restored)
        #expect(try await restoredDocs.life.read().shoppingLists.map(\.name) == ["Synthetic supplies"])
        #expect(try await restoredDocs.purchases.read().reviews.map(\.event) == [event.id])
        #expect(try await restoredDocs.overview.read(scope: restoredDocs.scope).cashFlowMode == .flow)
        let reader = NativeRelatedAttachmentSource(transport: source, keys: restored.keys)
        #expect(try await reader.download(attachment, spaceID: records.space) == bytes)
    }

    enum CopyEdits: CaseIterable {
        case local, remote, both
    }

    @Test(arguments: CopyEdits.allCases)
    func rotationUsesTheChangedSideOrKeepsBothConflictingVersions(edits: CopyEdits) async throws {
        let transport = NativeRelatedTestTransport(storage: storage, account: "owner", separatesCopies: true)
        let rotating = try NativeSyncTestDevice(space: records.space, cloud: cloud, relatedTransport: transport)
        let writer = try NativeSyncTestDevice(space: records.space, cloud: cloud, relatedTransport: transport)
        let restored = try NativeSyncTestDevice(space: records.space, cloud: cloud, relatedTransport: transport)
        defer { rotating.remove(); writer.remove(); restored.remove() }
        let event = try records.expense("5")
        try await rotating.commit(records.setup + [.event(event)], at: records.start)
        let attachment = try await populate(rotating, event: event)
        let original = try await rotating.engine.enable()
        _ = try await rotating.engine.sync()
        try await writer.engine.join(original)
        _ = try await writer.engine.sync()
        _ = try await rotating.engine.startRemoval()
        let next = try await rotating.engine.makeRemoval(removing: [try await writer.recordID()], grants: false)
        let pending = try #require(try await rotating.engine.pendingRemoval())
        let newSalt = try #require(pending.newSalt)
        if edits != .remote { try await renameList(on: rotating, to: "Local supplies") }
        if edits != .local {
            try await renameList(on: writer, to: "Remote supplies")
            _ = try await writer.engine.sync()
        }

        if edits == .both {
            do {
                _ = try await rotating.engine.completeRemoval()
                Issue.record("Removal silently chose one of the conflicting lists")
            } catch NativeSyncError.relatedConflict(let conflict) {
                #expect(conflict.object == .life && conflict.canPublish)
            }
            #expect(await cloud.zoneKeyRecord(salt: newSalt, spaceID: records.space) == .noRecord)
            try await rotating.engine.cancelRemoval()
            #expect(await cloud.zoneKeyRecord(salt: pending.oldSalt, spaceID: records.space) != .noZone)
            #expect(try await documents(rotating).life.read().shoppingLists.first?.name == "Local supplies")
            #expect(try await documents(writer).life.read().shoppingLists.first?.name == "Remote supplies")
        } else {
            _ = try await rotating.engine.completeRemoval()
            try await restored.engine.join(next.kit)
            _ = try await restored.engine.sync()
            let restoredName = try await documents(restored).life.read().shoppingLists.first?.name
            #expect(restoredName == (edits == .local ? "Local supplies" : "Remote supplies"))
            let reader = NativeRelatedAttachmentSource(transport: transport, keys: restored.keys)
            #expect(try await reader.download(attachment, spaceID: records.space) == bytes)
        }
    }

    private func renameList(on device: NativeSyncTestDevice, to name: String) async throws {
        let store = try await documents(device).life
        var data = try await store.read()
        let id = try #require(data.shoppingLists.first?.id)
        let index = try #require(data.shoppingLists.firstIndex { $0.id == id })
        data.shoppingLists[index].name = name
        _ = try await store.save(data, expectedRevision: data.revision)
    }

    @Test func sideStoreRecordOfAnotherDevice() async throws {
        let first = try device("owner"), second = try device("owner")
        defer { first.remove(); second.remove() }
        let event = try records.expense("9")
        try await first.commit(records.setup + [.event(event)], at: records.start)
        _ = try await populate(first, event: event)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        try await second.engine.join(kit)
        _ = try await second.engine.sync()
        let firstDocs = try await documents(first), secondDocs = try await documents(second)
        for (docs, name) in [(firstDocs, "Device A"), (secondDocs, "Device B")] {
            var book = try await docs.life.read()
            book.shoppingLists[0].name = name
            _ = try await docs.life.save(book, expectedRevision: book.revision)
        }
        _ = try await first.engine.sync()
        await #expect(throws: NativeSyncError.self) { _ = try await second.engine.sync() }
        #expect(await cloud.replaceCalls == 0)
        #expect(try await firstDocs.life.read().shoppingLists.first?.name == "Device A")
        #expect(try await secondDocs.life.read().shoppingLists.first?.name == "Device B")
    }

    @Test(arguments: [true, false]) @MainActor
    func staleChoicePreservesBothVersionsUntilTheUserChoosesAgain(keepThisDevice: Bool) async throws {
        let first = try device("owner"), second = try device("owner")
        defer { first.remove(); second.remove() }
        let event = try records.expense("9")
        try await first.commit(records.setup + [.event(event)], at: records.start)
        _ = try await populate(first, event: event)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        try await second.engine.join(kit)
        _ = try await second.engine.sync()
        let firstDocs = try await documents(first), secondDocs = try await documents(second)
        func rename(_ docs: NativeRelatedDocuments, to name: String) async throws {
            var book = try await docs.life.read()
            book.shoppingLists[0].name = name
            _ = try await docs.life.save(book, expectedRevision: book.revision)
        }
        let books = try NativeSyncSessionDevice.books(for: second)
        let session = NativeSyncSession(engine: second.engine, ledger: books) { _ in nil }
        await session.load()
        func conflict(after choice: NativeRelatedChoice?) async throws -> NativeRelatedConflict {
            await session.sync(choice: choice)
            guard case .relatedConflict(let conflict) = session.failure else {
                throw DomainValidationError.invalidState("expected a conflict")
            }
            return conflict
        }
        try await rename(firstDocs, to: "Device A")
        try await rename(secondDocs, to: "Device B")
        _ = try await first.engine.sync()
        let rejected = try await conflict(after: nil)
        try await rename(secondDocs, to: "Updated choice")
        let fresh = try await conflict(after: .init(conflict: rejected, keepLocal: true))
        #expect(fresh != rejected)
        #expect(try await firstDocs.life.read().shoppingLists.first?.name == "Device A")
        #expect(try await secondDocs.life.read().shoppingLists.first?.name == "Updated choice")
        await session.sync(choice: .init(conflict: fresh, keepLocal: keepThisDevice))
        #expect(session.failure == nil && !session.busy)
        _ = try await first.engine.sync()
        let selected = keepThisDevice ? "Updated choice" : "Device A"
        #expect(try await firstDocs.life.read().shoppingLists.first?.name == selected)
        #expect(try await secondDocs.life.read().shoppingLists.first?.name == selected)
        try await second.engine.disable()
        let directory = NativeRelatedSyncDisk.directory(second.directory, space: second.space)
        #expect(!FileManager.default.fileExists(atPath: directory.path))
    }

    @Test func keepingThisDeviceDropsAnAttachmentWhoseBodyIsGoneEverywhere() async throws {
        let first = try device("owner"), second = try device("owner")
        defer { first.remove(); second.remove() }
        let event = try records.expense("7")
        try await first.commit(records.setup + [.event(event)], at: records.start)
        let removed = try await populate(first, event: event)
        let kept = try await documents(first).attachments.add(
            Data("Synthetic kept payload".utf8), contentType: NativeAttachmentContent.pdf,
            to: .event(event.id), at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        try await second.engine.join(kit)
        _ = try await second.engine.sync()
        let firstDocs = try await documents(first), secondDocs = try await documents(second)
        try await firstDocs.attachments.remove(removed.id)
        _ = try await first.engine.sync()
        let added = try await secondDocs.attachments.add(
            Data("Synthetic second payload".utf8), contentType: NativeAttachmentContent.pdf,
            to: .event(event.id), at: records.start.addingTimeInterval(1))
        var found: NativeRelatedConflict?
        do { _ = try await second.engine.sync() } catch NativeSyncError.relatedConflict(let conflict) {
            found = conflict
        }
        let conflict = try #require(found)
        #expect(conflict.object == .attachments)
        _ = try await second.engine.sync(relatedChoice: .init(conflict: conflict, keepLocal: true))
        _ = try await first.engine.sync()
        let expected: Set = [kept, added]
        #expect(Set(try await secondDocs.attachments.attachments(for: .event(event.id))) == expected)
        #expect(Set(try await firstDocs.attachments.attachments(for: .event(event.id))) == expected)
    }

    @Test func personalDataCannotMoveToAnotherAccountAfterDisablingSync() async throws {
        let owner = try device("owner")
        defer { owner.remove() }
        let event = try records.expense("10")
        try await owner.commit(records.setup + [.event(event)], at: records.start)
        _ = try await populate(owner, event: event)
        let kit = try await owner.engine.enable()
        _ = try await owner.engine.sync()
        try await owner.engine.disable()
        await cloud.signIn("second-account")
        try await owner.engine.join(kit)
        let before = try await transport("owner").version(.purchases, in: records.space)
        await #expect(throws: NativeSyncError.accountUnavailable) { try await owner.engine.sync() }
        #expect(try await transport("owner").version(.purchases, in: records.space) == before)
        await cloud.signIn("account-a")
        _ = try await owner.engine.sync()
        let stores = try await documents(owner)
        #expect(try await stores.purchases.read().reviews.map(\.event) == [event.id])
    }

    @Test func localSaveRejectsLinksWithoutALedgerOwner() async throws {
        let owner = try device("owner")
        defer { owner.remove() }
        let stores = try await documents(owner)
        let ownerID = EntityID<LedgerEvent>()
        await #expect(throws: DomainValidationError.missingReference("related ledger record")) {
            try await stores.attachments.add(
                bytes, contentType: NativeAttachmentContent.pdf,
                to: .event(ownerID), at: records.start)
        }
        var purchases = NativePurchaseBook()
        purchases.update(.init(event: ownerID))
        let pending = purchases
        await #expect(throws: DomainValidationError.missingReference("related ledger record")) {
            try await stores.purchases.save(pending, expectedRevision: .initial)
        }
        #expect(try await stores.purchases.read() == NativePurchaseBook())
    }
}
