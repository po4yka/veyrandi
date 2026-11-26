import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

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
        try await second.engine.dismiss(conflict)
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
        try await second.engine.dismiss(conflict)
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
        #expect(await replica.keys.key(spaceID: source.space) == nil)
        let destinationKey = try #require(await owner.keys.key(spaceID: owner.space))
        #expect(await source.keys.key(spaceID: source.space) != destinationKey)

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
