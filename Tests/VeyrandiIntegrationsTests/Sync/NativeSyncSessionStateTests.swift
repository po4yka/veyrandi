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
