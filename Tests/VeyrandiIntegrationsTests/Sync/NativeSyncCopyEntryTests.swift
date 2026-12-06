import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiApplication
@testable import VeyrandiIntegrations

struct NativeSyncCopyEntryTests {
    private let records: NativeSyncRecords
    private let cloud = NativeSyncTestCloud()
    private let crypto = CryptoKitSyncCrypto()

    init() throws { records = try NativeSyncRecords() }

    private func enabled() async throws -> (NativeSyncTestDevice, NativeSyncRecoveryKit) {
        let device = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic iPhone")
        try await device.commit(records.setup, at: records.start)
        let kit = try await device.engine.enable()
        _ = try await device.engine.sync(at: records.start)
        return (device, kit)
    }

    private func newCopy(after oldKit: NativeSyncRecoveryKit) async throws -> (
        NativeSyncTestDevice, NativeSyncRecoveryKit
    ) {
        let maker = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Synthetic Mac")
        try await maker.engine.join(oldKit)
        try await maker.engine.disable()
        try await cloud.removeCurrentCopy(spaceID: records.space)
        let kit = try await maker.engine.enable()
        _ = try await maker.engine.sync(at: records.start.addingTimeInterval(30))
        return (maker, kit)
    }

    private func restore(_ kit: NativeSyncRecoveryKit) async throws {
        let key = try crypto.newKey()
        let record = try crypto.seal(key, epoch: 1, with: kit)
        await cloud.restore(
            record, zone: try crypto.sealZone(key, salt: record.salt, parents: [], carried: Data(), with: kit))
    }

    private func cloudKey(_ kit: NativeSyncRecoveryKit) async throws -> NativeSyncKey {
        try crypto.open(try #require(await cloud.key), epoch: 1, with: kit)
    }

    private func openCommands(with key: NativeSyncKey) async throws -> (opened: Int, other: Int) {
        let envelopes = try await cloud.fetch(spaceID: records.space, after: nil).envelopes
        let opened = envelopes.filter { (try? crypto.open($0, key: key)) != nil }.count
        return (opened, envelopes.count - opened)
    }

    @Test func bookThatHadAMemberRemoval() async throws {
        let (device, oldKit) = try await enabled()
        defer { device.remove() }
        for epoch in 2...3 {
            try await device.keys.saveEpochKey(try crypto.newKey(), epoch: epoch, spaceID: records.space)
        }
        let (maker, kit) = try await newCopy(after: oldKit)
        defer { maker.remove() }
        try await device.engine.join(kit)
        #expect(try await device.keys.epochKeys(spaceID: records.space).isEmpty)
        try await device.commit([.event(records.expense("4.00"))], at: records.start.addingTimeInterval(60))
        _ = try await device.engine.sync(at: records.start.addingTimeInterval(90))
        let envelopes = try await cloud.fetch(spaceID: records.space, after: nil).envelopes
        #expect(!envelopes.isEmpty)
        #expect(envelopes.allSatisfy { $0.header.epoch == 1 })
        #expect(try await openCommands(with: cloudKey(kit)).other == 0)
    }

    @Test func deviceThatMovesKeepsItsSyncID() async throws {
        let (device, oldKit) = try await enabled()
        defer { device.remove() }
        let before = try #require(await device.keys.grantKey(spaceID: records.space))
        let (maker, kit) = try await newCopy(after: oldKit)
        defer { maker.remove() }
        try await device.engine.join(kit)
        _ = try await device.engine.sync(at: records.start.addingTimeInterval(60))
        #expect(await device.keys.grantKey(spaceID: records.space) == before)
        let status = try await maker.engine.sync(at: records.start.addingTimeInterval(90))
        let moved = try #require(status.devices.first { $0.name == "Synthetic iPhone" })
        #expect(moved.syncID == before.syncID)
        #expect(moved.publicKey == before.publicKey)
        let vault = try #require(await device.keys.vault(spaceID: records.space))
        #expect(vault.leftCopies.count == 1)
        #expect(vault.kitMarks.count == 2)
        #expect(moved.entered == vault.lastCopy?.entered)
    }

    @Test func interruptedMoveKeepsTheOldCopy() async throws {
        let (device, oldKit) = try await enabled()
        defer { device.remove() }
        let oldVault = try #require(await device.keys.vault(spaceID: records.space))
        let (maker, kit) = try await newCopy(after: oldKit)
        defer { maker.remove() }
        await device.keys.failNextEpochSave()
        await #expect(throws: NativeSyncError.transport) { try await device.engine.join(kit) }
        let vault = try #require(await device.keys.vault(spaceID: records.space))
        #expect(vault == oldVault)
        #expect(try vault.kit() == oldKit)
        #expect(!vault.held(kitMark: crypto.kitMark(of: kit)))
        await #expect(throws: NativeSyncError.stopStored) {
            _ = try await device.engine.sync(at: records.start.addingTimeInterval(60))
        }
        #expect(try await openCommands(with: cloudKey(kit)).other == 0)
    }

    @Test func syncStateOfAnotherCopy() async throws {
        let (device, oldKit) = try await enabled()
        defer { device.remove() }
        try await device.commit([.event(records.expense("4.00"))], at: records.start.addingTimeInterval(10))
        _ = try await device.engine.sync(at: records.start.addingTimeInterval(20))
        let oldState = try #require(try await device.state.read(spaceID: records.space))
        let (maker, kit) = try await newCopy(after: oldKit)
        defer { maker.remove() }
        try await device.engine.join(kit)
        try await device.state.save(oldState, spaceID: records.space)
        _ = try await device.engine.sync(at: records.start.addingTimeInterval(60))
        let state = try #require(try await device.state.read(spaceID: records.space))
        #expect(state.salt == (await cloud.key)?.salt)
        #expect(state.salt != oldState.salt)
        let commands = try await openCommands(with: cloudKey(kit))
        #expect(commands.other == 0)
        #expect(await cloud.count == 2)
        #expect(state.uploaded.count == 2)
    }

    @Test func syncOffDuringAStop() async throws {
        let (device, kit) = try await enabled()
        defer { device.remove() }
        var vault = try #require(await device.keys.vault(spaceID: records.space))
        vault.stop = .init(reason: .laterGrant, storedAt: records.start)
        vault.stops = 1
        try await device.keys.write(vault)
        try await device.engine.disable()
        let off = try #require(await device.keys.vault(spaceID: records.space))
        #expect(off.stop == vault.stop)
        #expect(off.stops == 1)
        #expect(try off.key() == nil && off.kit() == nil)
        #expect(off.lastCopy == vault.lastCopy)
        #expect(await device.keys.grantKey(spaceID: records.space) == nil)
        await #expect(throws: NativeSyncError.stopStored) { try await device.engine.join(kit) }
        try await cloud.removeCurrentCopy(spaceID: records.space)
        await #expect(throws: NativeSyncError.stopStored) { _ = try await device.engine.enable() }
        #expect(await cloud.key == nil)
    }

    @Test func aTurnOnThatMeetsAnotherKeyRecordKeepsTheItem() async throws {
        let (device, oldKit) = try await enabled()
        defer { device.remove() }
        let before = try #require(await device.keys.vault(spaceID: records.space))
        let grant = try #require(await device.keys.grantKey(spaceID: records.space))
        let (maker, _) = try await newCopy(after: oldKit)
        defer { maker.remove() }
        await #expect(throws: NativeSyncError.alreadyEnabled) { _ = try await device.engine.enable() }
        let after = try #require(await device.keys.vault(spaceID: records.space))
        #expect(try after.key() == before.key() && after.kit() == before.kit())
        #expect(after.lastCopy == before.lastCopy && after.leftCopies == before.leftCopies)
        #expect(after.kitMarks == before.kitMarks)
        #expect(await device.keys.grantKey(spaceID: records.space) == grant)
    }

    @Test func aDeviceThatEntersItsOwnLastCopyAgainKeepsTheDateOfEntry() async throws {
        let (device, kit) = try await enabled()
        defer { device.remove() }
        let entered = try #require(await device.keys.vault(spaceID: records.space)?.lastCopy?.entered)
        try await device.engine.disable()
        try await device.engine.join(kit)
        let vault = try #require(await device.keys.vault(spaceID: records.space))
        #expect(vault.lastCopy?.entered == entered)
        #expect(vault.leftCopies.isEmpty)
    }

    @Test func aHeldKitOpensOnlyTheOwnLastCopy() async throws {
        let (device, oldKit) = try await enabled()
        defer { device.remove() }
        let (maker, kit) = try await newCopy(after: oldKit)
        defer { maker.remove() }
        try await device.engine.join(kit)
        try await device.engine.disable()
        try await cloud.removeCurrentCopy(spaceID: records.space)
        try await restore(oldKit)
        await #expect(throws: NativeSyncError.heldKit) { try await device.engine.join(oldKit) }
        #expect(try await device.keys.key(spaceID: records.space) == nil)
    }

    @Test func startAgainOnThisDevice() async throws {
        let (device, oldKit) = try await enabled()
        defer { device.remove() }
        await #expect(throws: NativeSyncError.alreadyEnabled) { try await device.engine.startAgain() }
        try await device.engine.disable()
        try await cloud.removeCurrentCopy(spaceID: records.space)
        try await restore(oldKit)
        await #expect(throws: NativeSyncError.heldKit) { try await device.engine.join(oldKit) }
        try await device.engine.startAgain()
        #expect(await device.keys.vault(spaceID: records.space) == nil)
        #expect(await device.keys.grantKey(spaceID: records.space) == nil)
        #expect(try await device.book().accounts.count == 1)
        try await device.engine.join(oldKit)
        #expect(try await device.engine.sync(at: records.start.addingTimeInterval(60)).enabled)
        #expect(await device.keys.vault(spaceID: records.space)?.leftCopies.isEmpty == true)
    }

    @Test func aDeviceWhoseItemIsGoneActsAsANewDevice() async throws {
        let (device, oldKit) = try await enabled()
        defer { device.remove() }
        try await device.engine.disable()
        try await cloud.removeCurrentCopy(spaceID: records.space)
        try await restore(oldKit)
        await device.keys.removeVault(spaceID: records.space)
        try await device.engine.join(oldKit)
        let vault = try #require(await device.keys.vault(spaceID: records.space))
        #expect(vault.kitMarks.count == 1 && vault.leftCopies.isEmpty && vault.stop == nil)
    }
}

struct NativeSyncVaultTests {
    private let crypto = CryptoKitSyncCrypto()
    private let space = SpaceID()

    private func random() -> Data { Data((0..<32).map { _ in UInt8.random(in: 0...255) }) }

    @discardableResult
    private func entered(_ vault: inout NativeSyncVault) throws -> Bool {
        let kit = try crypto.newRecoveryKit(spaceID: space)
        let salt = random()
        let carried = try (0..<10).map { _ in try NativeSyncParentKey(salt: random(), key: random()) }
        return vault.enter(
            .init(
                salt: salt, sealed: random(), entered: Date(), parentKey: try crypto.parentKey(of: kit, salt: salt),
                carried: carried),
            key: try crypto.newKey(), kit: kit, kitMark: crypto.kitMark(of: kit))
    }

    @Test func eachMoveKeepsTheLeftCopiesAndAtMost48ParentKeys() throws {
        var vault = NativeSyncVault(spaceID: space)
        for _ in 0..<60 { try entered(&vault) }
        #expect(vault.leftCopies.count == 59)
        #expect(vault.parentKeys.count == NativeSyncParentKey.limit)
        #expect(vault.leftCopies.prefix(47).allSatisfy { $0.parentKey != nil })
        #expect(vault.leftCopies.dropFirst(47).allSatisfy { $0.parentKey == nil })
        #expect(vault.lastCopy?.carried.isEmpty == true)
        #expect(vault.kitMarks.count == 60)
    }

    @Test func fullListsOfKitMarksAndLeftCopiesAddNoEntry() throws {
        var vault = NativeSyncVault(spaceID: space)
        for _ in 0..<NativeSyncVault.listLimit {
            let complete = try entered(&vault)
            #expect(complete)
        }
        #expect(vault.kitMarks.count == NativeSyncVault.listLimit)
        #expect(vault.leftCopies.count == NativeSyncVault.listLimit - 1)
        let firstMark = try #require(vault.kitMarks.first)
        let lastCopyBefore = try #require(vault.lastCopy)
        let markFull = try entered(&vault)
        #expect(!markFull)
        #expect(vault.kitMarks.count == NativeSyncVault.listLimit && vault.held(kitMark: firstMark))
        #expect(vault.leftCopies.count == NativeSyncVault.listLimit)
        #expect(vault.leftCopies.first?.salt == lastCopyBefore.salt)
        let oldestLeft = try #require(vault.leftCopies.last)
        let bothFull = try entered(&vault)
        #expect(!bothFull)
        #expect(vault.leftCopies.count == NativeSyncVault.listLimit)
        #expect(vault.leftCopies.last == oldestLeft)
        #expect(vault.kitMarks.count == NativeSyncVault.listLimit)
    }

    @Test func aFullListOfOtherCopiesAddsNoEntry() {
        var vault = NativeSyncVault(spaceID: space)
        let salts = (0..<NativeSyncVault.listLimit).map { _ in random() }
        var results: [Bool] = []
        for salt in salts { results.append(vault.addOtherCopy(salt)) }
        results.append(vault.addOtherCopy(salts[0]))
        #expect(results.allSatisfy { $0 })
        let added = vault.addOtherCopy(random())
        #expect(!added)
        #expect(vault.otherCopies == salts)
    }

    @Test func refusedListsKeepTheNewest200() throws {
        var vault = NativeSyncVault(spaceID: space)
        for index in 0..<250 {
            vault.refuse(zone: .init(zone: "zone-\(index)", recordHash: random(), grantHash: nil))
            vault.refuse(recordHash: Data([UInt8(index % 256), UInt8(index / 256)]))
        }
        #expect(vault.refusedZones.count == NativeSyncVault.listLimit)
        #expect(vault.refusedZones.first?.zone == "zone-50")
        #expect(vault.refusedRecords.count == NativeSyncVault.listLimit)
    }

    @Test func theListOfSyncIDsDropsNoListedDevice() throws {
        var vault = NativeSyncVault(spaceID: space)
        let ids = (0..<NativeSyncVault.listLimit).map { _ in NativeSyncID(publicKey: random()) }
        for id in ids {
            let added = vault.noteFirstRead(of: id, at: Date(), keeping: [])
            #expect(added)
        }
        let fresh = NativeSyncID(publicKey: random())
        let refused = vault.noteFirstRead(of: fresh, at: Date(), keeping: Set(ids))
        #expect(!refused)
        #expect(vault.firstRead(of: fresh) == nil)
        #expect(ids.allSatisfy { vault.firstRead(of: $0) != nil })
        let replaced = vault.noteFirstRead(of: fresh, at: Date(), keeping: Set(ids.dropFirst()))
        #expect(replaced)
        #expect(vault.firstRead(of: ids[0]) == nil)
        #expect(vault.firstRead(of: fresh) != nil)
        #expect(vault.firstReads.count == NativeSyncVault.listLimit)
    }
}
