import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@testable import VeyrandiIntegrations

/// The session shows the state that the engine has after a failure, and Turn off is not lost to a sync.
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

    @Test func removedDeviceShowsSyncOffAndKeepsTheReason() async throws {
        let first = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPhone")
        defer { first.remove() }
        try await first.commit(records.setup, at: records.start)
        let kit = try await first.engine.enable()
        _ = try await first.engine.sync()
        let tablet = try await device(empty: true)
        defer { tablet.remove() }
        // The engine of the test device has a device identity, so another device can remove it.
        let session = NativeSyncSession(engine: tablet.device.engine, ledger: tablet.books) { _ in nil }
        #expect(await session.join(text: kit.text))
        #expect(session.status.enabled)
        _ = try await first.engine.sync()
        try await first.engine.removeDevice(tablet.device.deviceID)
        await session.sync()
        #expect(session.failure == .deviceRemoved)
        #expect(session.status == .off)
        #expect(tablet.books.waitingToSync.isEmpty)
        // The periodic sync that follows must not clear the reason.
        await session.sync()
        #expect(session.failure == .deviceRemoved)
        #expect(session.status == .off)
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
        // The interrupted sync ends without a key; that is the result of Turn off, not a failure.
        #expect(phone.session.failure == nil)
        #expect(try await phone.engine.recoveryKit() == nil)
    }
}
