import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@testable import VeyrandiIntegrations

@MainActor
struct NativeSyncSessionBehaviorTests {
    private let records: NativeSyncRecords
    private let cloud = NativeSyncTestCloud()

    init() throws { records = try NativeSyncRecords() }

    private func device(
        empty: Bool = false, state: (any NativeSyncStateStore)? = nil
    ) async throws -> NativeSyncSessionDevice {
        let device = try NativeSyncSessionDevice(space: records.space, cloud: cloud, state: state)
        if !empty { try await device.device.commit(records.setup, at: records.start) }
        await device.books.load()
        return device
    }

    private func firstDevice() async throws -> (NativeSyncTestDevice, NativeSyncRecoveryKit, LedgerEvent) {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        try await first.commit(records.setup, at: records.start)
        let event = try records.expense("12.50")
        try await first.commit([.event(event)], at: records.start.addingTimeInterval(1))
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        return (first, kit, event)
    }

    @Test func turnOnRevealsTheKitAndMarksOnlyUnacknowledgedRecords() async throws {
        let phone = try await device()
        defer { phone.remove() }
        #expect(phone.session.spaceID == records.space)
        await phone.session.load()
        #expect(phone.session.status == .off)
        await phone.session.enable()
        let kit = try #require(phone.session.revealedKit)
        #expect(try await phone.engine.recoveryKit() == kit)
        #expect(phone.session.status.enabled)
        #expect(phone.session.status.waitingCommands == 0)
        #expect(phone.session.failure == nil)
        #expect(!phone.session.busy)
        let event = try records.expense("7.25")
        try await phone.device.commit([.event(event)], at: records.start.addingTimeInterval(5))
        await phone.session.load()
        #expect(phone.session.status.waitingEvents == [event.id.rawValue])
        #expect(phone.books.waitingToSync == [event.id])
        await phone.session.sync()
        #expect(phone.session.status.waitingEvents.isEmpty)
        #expect(phone.books.waitingToSync.isEmpty)
        #expect(phone.books.book?.events.map(\.id) == [event.id])
        #expect(await cloud.count == 2)
    }

    @Test func loadKeepsSyncErrorsAndReportsOtherErrorsAsTransport() async throws {
        let damaged = try await device(state: NativeSyncFailingState(error: NativeSyncError.damaged))
        defer { damaged.remove() }
        await damaged.session.load()
        #expect(damaged.session.failure == .damaged)
        #expect(damaged.session.status == .off)
        let unreadable = try await device(state: NativeSyncFailingState(error: CocoaError(.fileReadCorruptFile)))
        defer { unreadable.remove() }
        await unreadable.session.load()
        #expect(unreadable.session.failure == .transport)
        #expect(unreadable.session.status == .off)
    }

    @Test func unreadableKitTextFailsWithoutOpeningABook() async throws {
        let phone = try await device()
        defer { phone.remove() }
        #expect(await phone.session.join(text: NativeSyncRecoveryKit.prefix + ":not-a-kit") == false)
        #expect(phone.session.failure == .wrongRecoveryKit)
        #expect(phone.opener.kits.isEmpty)
        #expect(phone.session.status == .off)
    }

    @Test func kitOfAnotherBookGoesToTheBookOpener() async throws {
        let phone = try await device()
        defer { phone.remove() }
        let other = try CryptoKitSyncCrypto().newRecoveryKit(spaceID: SpaceID())
        phone.opener.result = .bookOnThisDevice
        #expect(await phone.session.join(text: other.text) == false)
        #expect(phone.session.failure == .bookOnThisDevice)
        phone.opener.result = nil
        #expect(await phone.session.join(text: "  " + other.text + "\n"))
        #expect(phone.session.failure == nil)
        #expect(phone.opener.kits == [other, other])
        #expect(!phone.session.busy)
        #expect(phone.session.status == .off)
        #expect(try await phone.engine.recoveryKit() == nil)
    }

    @Test func wrongKitChangesNothingAndTheRightKitCopiesTheBook() async throws {
        let (first, kit, event) = try await firstDevice()
        defer { first.remove() }
        let tablet = try await device(empty: true)
        defer { tablet.remove() }
        let wrong = try CryptoKitSyncCrypto().newRecoveryKit(spaceID: records.space)
        #expect(await tablet.session.join(text: wrong.text) == false)
        #expect(tablet.session.failure == .wrongRecoveryKit)
        #expect(tablet.session.status == .off)
        #expect(tablet.books.book?.events.isEmpty == true)
        #expect(await tablet.session.join(text: kit.text))
        #expect(tablet.session.failure == nil)
        #expect(tablet.session.status.enabled)
        #expect(tablet.session.status.waitingCommands == 0)
        #expect(tablet.session.revealedKit == nil)
        #expect(tablet.opener.kits.isEmpty)
        let source = try await first.book()
        #expect(tablet.books.book?.events.map(\.id) == [event.id])
        #expect(tablet.books.book?.accounts == source.accounts)
        #expect(tablet.books.book?.openings == source.openings)
    }

    @Test func syncWhileOffSendsNothing() async throws {
        let phone = try await device()
        defer { phone.remove() }
        await phone.session.sync()
        #expect(phone.session.status == .off)
        #expect(phone.session.failure == nil)
        #expect(try await cloud.fetch(spaceID: records.space, after: nil).envelopes.isEmpty)
        #expect(await cloud.key == nil)
    }

    @Test func failedSyncKeepsTheMarkersUntilALaterSyncSucceeds() async throws {
        let phone = try await device()
        defer { phone.remove() }
        await phone.session.enable()
        let event = try records.expense("3")
        try await phone.device.commit([.event(event)], at: records.start.addingTimeInterval(5))
        await phone.session.load()
        await phone.cloud.fail(with: NativeSyncError.accountUnavailable)
        await phone.session.sync()
        #expect(phone.session.failure == .accountUnavailable)
        #expect(phone.session.status.enabled)
        #expect(phone.books.waitingToSync == [event.id])
        await phone.cloud.fail(with: URLError(.notConnectedToInternet))
        await phone.session.sync()
        #expect(phone.session.failure == .transport)
        #expect(phone.books.waitingToSync == [event.id])
        await phone.cloud.fail(with: nil)
        await phone.session.sync()
        #expect(phone.session.failure == nil)
        #expect(phone.books.waitingToSync.isEmpty)
        #expect(await cloud.count == 2)
    }

    @Test func failedSyncWithNoLocalEditsDoesNotShowAnEmptyOutbox() async throws {
        let phone = try await device()
        defer { phone.remove() }
        await phone.session.enable()
        #expect(phone.session.showsEmptyOutbox)
        await phone.cloud.fail(with: URLError(.notConnectedToInternet))
        await phone.session.sync()
        #expect(phone.session.failure == .transport)
        #expect(phone.session.status.waitingCommands == 0)
        #expect(!phone.session.showsEmptyOutbox)
        await phone.cloud.fail(with: nil)
        await phone.session.sync()
        #expect(phone.session.showsEmptyOutbox)
    }

    @Test func cancelledSyncKeepsTheEarlierFailure() async throws {
        let phone = try await device()
        defer { phone.remove() }
        await phone.session.enable()
        await phone.cloud.fail(with: NativeSyncError.accountUnavailable)
        await phone.session.sync()
        #expect(phone.session.failure == .accountUnavailable)
        await phone.cloud.fail(with: CancellationError())
        await phone.session.sync()
        #expect(phone.session.failure == .accountUnavailable)
        #expect(phone.session.status.enabled)
        #expect(!phone.session.busy)
    }

    @Test func turnOffForgetsTheKitAndTheMarkersButICloudKeepsItsCopy() async throws {
        let phone = try await device()
        defer { phone.remove() }
        await phone.session.enable()
        let event = try records.expense("4")
        try await phone.device.commit([.event(event)], at: records.start.addingTimeInterval(5))
        await phone.session.load()
        #expect(phone.books.waitingToSync == [event.id])
        await phone.session.disable()
        #expect(phone.session.revealedKit == nil)
        #expect(phone.session.status == .off)
        #expect(phone.session.failure == nil)
        #expect(phone.books.waitingToSync.isEmpty)
        #expect(try await phone.engine.recoveryKit() == nil)
        #expect(await cloud.key != nil)
        #expect(await cloud.count == 1)
    }

    @Test func kitIsShownOnlyOnRequest() async throws {
        let phone = try await device()
        defer { phone.remove() }
        await phone.session.showKit()
        #expect(phone.session.revealedKit == nil)
        await phone.session.enable()
        let kit = try #require(phone.session.revealedKit)
        phone.session.hideKit()
        #expect(phone.session.revealedKit == nil)
        await phone.session.showKit()
        #expect(phone.session.revealedKit == kit)
        phone.session.hideKit()
        #expect(phone.session.revealedKit == nil)
        #expect(phone.session.status.enabled)
    }

    enum DeviceChoice: CaseIterable, Sendable { case first, tablet, resumeTablet }

    @Test(arguments: DeviceChoice.allCases)
    func choosingAReviewedEditPublishesItAndClosesTheConflict(choice: DeviceChoice) async throws {
        let (first, kit, _) = try await firstDevice()
        defer { first.remove() }
        let tablet = try await device(empty: true)
        defer { tablet.remove() }
        #expect(await tablet.session.join(text: kit.text))
        let original = try #require(try await first.book().events.first)
        let (fromFirst, firstExpected) = try records.edit(original, note: "First device")
        let (fromTablet, tabletExpected) = try records.edit(original, note: "Tablet")
        try await first.commit([.event(fromFirst)], expected: firstExpected, at: records.start.addingTimeInterval(10))
        try await tablet.device.commit(
            [.event(fromTablet)], expected: tabletExpected, at: records.start.addingTimeInterval(20))
        _ = try await first.engine.sync()
        await tablet.session.sync()
        let conflict = try #require(tablet.session.status.conflicts.first)
        #expect(!tablet.session.showsEmptyOutbox)
        #expect(tablet.session.status.conflicts.map(\.origin) == [.thisDevice])
        #expect(tablet.books.book?.events.first?.content.note == "First device")
        let versions = try #require(await tablet.session.versions(of: conflict))
        #expect(versions.records.first?.current?.content.note == "First device")
        #expect(versions.records.first?.rejected?.content.note == "Tablet")
        switch choice {
        case .tablet:
            #expect(await tablet.session.keepRejected(versions))
        case .first:
            #expect(await tablet.session.dismiss(versions))
        case .resumeTablet:
            try await tablet.device.ledger.resolve(
                versions, keepRejected: true, alreadyDismissed: false, at: records.start.addingTimeInterval(30))
            let saved = try await tablet.device.book().generation
            let resumed = try #require(await tablet.session.versions(of: conflict))
            #expect(resumed.status == .applied)
            #expect(await tablet.session.dismiss(resumed))
            #expect(try await tablet.device.book().generation == saved)
        }
        #expect(tablet.session.status.conflicts.isEmpty)
        #expect(tablet.session.failure == nil)
        let kept = choice == .first ? "First device" : "Tablet"
        #expect(tablet.books.book?.events.first?.content.note == kept)
        _ = try await first.engine.sync()
        #expect(try await first.book().events.first?.content.note == kept)
    }

    @Test func busySessionIgnoresNewRequestsUntilTheRunningOneEnds() async throws {
        let phone = try await device()
        defer { phone.remove() }
        await phone.cloud.gate.close()
        let turnOn = Task { await phone.session.enable() }
        await phone.cloud.gate.arrival()
        #expect(phone.session.busy)
        await phone.session.disable()
        await phone.session.showKit()
        let other = try CryptoKitSyncCrypto().newRecoveryKit(spaceID: SpaceID())
        #expect(await phone.session.join(text: other.text) == false)
        #expect(phone.opener.kits.isEmpty)
        #expect(phone.session.revealedKit == nil)
        #expect(phone.session.failure == nil)
        await phone.cloud.gate.open()
        await turnOn.value
        #expect(!phone.session.busy)
        #expect(phone.session.revealedKit != nil)
        #expect(phone.session.status.enabled)
        #expect(try await phone.engine.recoveryKit() == phone.session.revealedKit)
    }
}

@MainActor
struct NativeSyncSessionDevice {
    let device: NativeSyncTestDevice
    let cloud: NativeSyncSessionCloud
    let engine: NativeSyncEngine
    let books: NativeLedgerSession
    let opener = NativeSyncBookOpener()
    let session: NativeSyncSession

    init(space: SpaceID, cloud shared: NativeSyncTestCloud, state: (any NativeSyncStateStore)?) throws {
        device = try NativeSyncTestDevice(space: space, cloud: shared)
        let root = device.directory
        cloud = NativeSyncSessionCloud(cloud: shared)
        engine = NativeSyncEngine(
            spaceID: space,
            services: .init(
                ledger: device.ledger, transport: cloud, crypto: CryptoKitSyncCrypto(), keys: NativeSyncTestKeys(),
                state: state ?? NativeSyncStateDisk(root: root.appending(path: "session"))), now: Date.init)
        books = try Self.books(for: device)
        let opener = opener
        session = NativeSyncSession(engine: engine, ledger: books, joinOtherBook: { kit in opener.open(kit) })
    }

    static func books(for device: NativeSyncTestDevice) throws -> NativeLedgerSession {
        let space = device.space, root = device.directory
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: root.appending(path: "reviews.sqlite"), spaceID: space)
        return NativeLedgerSession(
            repository: device.ledger,
            draftStore: try SwiftDataEntryDraftStore(storeURL: root.appending(path: "drafts.sqlite"), spaceID: space),
            entryDefaultsStore: try SwiftDataEntryDefaultsStore(storeURL: root.appending(path: "defaults.sqlite")),
            reviewStore: reviews,
            planningDraftStore: try SwiftDataPlanningDraftStore(
                storeURL: root.appending(path: "planning.sqlite"), spaceID: space),
            executor: SwiftDataReviewedCommandExecutor(ledger: device.ledger, reviews: reviews),
            spaceID: space, deviceID: device.deviceID, now: Date.init)
    }

    func remove() { device.remove() }
}

@MainActor
final class NativeSyncBookOpener {
    private(set) var kits: [NativeSyncRecoveryKit] = []
    var result: NativeSyncError?

    func open(_ kit: NativeSyncRecoveryKit) -> NativeSyncError? {
        kits.append(kit)
        return result
    }
}

actor NativeSyncSessionCloud: NativeSyncCloudForwarding {
    func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) {}
    func accountIdentity() -> String? { "synthetic" }
    func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool) -> Bool { false }
    let gate = NativeSyncSessionGate()
    private let cloud: NativeSyncTestCloud
    private var failure: (any Error)?

    init(cloud: NativeSyncTestCloud) { self.cloud = cloud }

    func fail(with error: (any Error)?) { failure = error }

    func accountAvailable() async throws -> Bool {
        await gate.pass()
        if let failure { throw failure }
        return await cloud.accountAvailable()
    }
    nonisolated var forwarded: NativeSyncTestCloud { cloud }
    func upload(_ envelopes: [NativeSyncEnvelope], salt: Data?, spaceID: SpaceID) async throws -> NativeSyncUpload {
        try await cloud.upload(envelopes, salt: salt, spaceID: spaceID)
    }
    func fetch(salt: Data?, spaceID: SpaceID, after token: Data?) async throws
        -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?)
    {
        try await cloud.fetch(salt: salt, spaceID: spaceID, after: token)
    }
}

actor NativeSyncSessionGate {
    private var closed = false
    private var arrived = false
    private var held: [CheckedContinuation<Void, Never>] = []
    private var watcher: CheckedContinuation<Void, Never>?

    func close() {
        closed = true
        arrived = false
    }

    func pass() async {
        guard closed else { return }
        arrived = true
        watcher?.resume()
        watcher = nil
        await withCheckedContinuation { held.append($0) }
    }

    func arrival() async {
        guard !arrived else { return }
        await withCheckedContinuation { watcher = $0 }
    }

    func open() {
        closed = false
        held.forEach { $0.resume() }
        held = []
    }
}

struct NativeSyncFailingState: NativeSyncStateStore {
    func copyTarget(spaceID: SpaceID) throws -> NativeCloudCopyTarget? { throw error }
    func setCopyTarget(_ target: NativeCloudCopyTarget?, spaceID: SpaceID) throws { throw error }
    let error: any Error

    func read(spaceID: SpaceID) throws -> NativeSyncState? { throw error }
    func save(_ state: NativeSyncState, spaceID: SpaceID) throws { throw error }
    func remove(spaceID: SpaceID, deletingBook: Bool) throws { throw error }
}
