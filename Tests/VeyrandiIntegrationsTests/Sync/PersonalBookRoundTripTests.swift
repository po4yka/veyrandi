import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct PersonalBookRoundTripTests {
    @Test(arguments: [true, false])
    func offlineExpensesArriveOnceAfterCiphertextReplay(macStarts: Bool) async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        let mac = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "Mac")
        let phone = try NativeSyncTestDevice(space: records.space, cloud: cloud, name: "iPhone")
        defer { mac.remove(); phone.remove() }

        let (origin, joining) = macStarts ? (mac, phone) : (phone, mac)
        try await origin.commit(records.setup, at: records.start)
        let kit = try await origin.engine.enable()
        _ = try await origin.engine.sync()
        try await joining.engine.join(NativeSyncRecoveryKit(text: kit.text))
        _ = try await joining.engine.sync()

        await cloud.setAvailable(false)
        let lunch = try await enterExpense("12.50", note: "Mac synthetic lunch", on: mac, records: records)
        let ride = try await enterExpense("8.25", note: "iPhone synthetic ride", on: phone, records: records)
        for (device, expense) in [(mac, lunch), (phone, ride)] {
            await #expect(throws: NativeSyncError.accountUnavailable) { _ = try await device.engine.sync() }
            #expect(try await device.book().events.map(\.id) == [expense])
            #expect(try await device.engine.status().waitingEvents == [expense.rawValue])
        }

        await cloud.setAvailable(true)
        for device in [joining, origin, joining] { _ = try await device.engine.sync() }
        let envelopes = try await cloud.fetch(spaceID: records.space, after: nil).envelopes
            .filter { $0.header.format == NativeSyncHeader.format }
        #expect(envelopes.count == 3)
        for device in [mac, phone] {
            let book = try await device.book()
            #expect(Set(book.events.map(\.id)) == [lunch, ride])
            #expect(book.events.count == 2)
        }
        for envelope in envelopes {
            #expect(envelope.sealed.range(of: Data("synthetic lunch".utf8)) == nil)
            #expect(envelope.sealed.range(of: Data("synthetic ride".utf8)) == nil)
        }
        _ = await cloud.upload(envelopes, spaceID: records.space)
        for device in [origin, joining] {
            let read = try await device.ledger.read(spaceID: device.space)
            let store = try SwiftDataLedgerRepository(
                storeURL: device.directory.appending(path: "ledger.sqlite"), spaceID: device.space,
                localOwner: LocalIdentity(id: read.basis.principal, displayName: "Synthetic device owner"))
            let reopened = NativeSyncEngine(
                spaceID: device.space,
                services: .init(
                    ledger: store, transport: cloud, crypto: CryptoKitSyncCrypto(), keys: device.keys,
                    state: device.state, device: .init(id: device.deviceID)))
            let status = try await reopened.sync()
            let book = try await store.read(spaceID: device.space).ledger
            #expect(status.waitingCommands == 0 && status.conflicts.isEmpty && status.damaged == 0)
            #expect(book.events.count == 2)
            #expect(Set(book.events.map(\.id)) == [lunch, ride])
            let balance = try book.balance(for: .init(spaceID: records.space, id: records.unit.id), asOf: records.day)
            let expected = try Money("479.25", currency: .eur)
            #expect(balance.basis == .anchored(expected))
        }
    }

    private func enterExpense(
        _ amount: String, note: String, on device: NativeSyncTestDevice, records: NativeSyncRecords
    ) async throws -> EntityID<LedgerEvent> {
        let read = try await device.ledger.read(spaceID: device.space)
        var draft = NativeEntryDraft(spaceID: device.space, date: records.day)
        draft.source = .init(spaceID: device.space, id: records.unit.id)
        draft.note = note
        let instant = records.start.addingTimeInterval(1)
        let entry = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money(amount, currency: .eur)), read: read, deviceID: device.deviceID,
            instant: instant)
        _ = try await device.ledger.commit(entry.command, expectedBasis: read.basis, at: instant)
        return draft.eventID
    }

    @Test func joiningValidatesTheKitAndPreservesTheLocalBookAcrossReopen() async throws {
        let records = try NativeSyncRecords()
        let cloud = NativeSyncTestCloud()
        let phone = try NativeSyncTestDevice(space: records.space, cloud: cloud)
        defer { phone.remove() }
        try await phone.commit(records.setup, at: records.start)
        let kit = try await phone.engine.enable()
        _ = try await phone.engine.sync()

        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let identity = try NativeLocalStoreIdentity.loadOrCreate(root: root)
        let local = SpaceID(identity.spaceID)
        let url = root.appending(path: "ledger.sqlite")
        let owner = try LocalIdentity(id: .init(identity.ownerID), displayName: "Local")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: root, currentLedgerURL: url, currentSpaceID: local, owner: owner)
        let original = try SwiftDataLedgerRepository(storeURL: url, spaceID: local, localOwner: owner)
        let empty = try await original.read(spaceID: local)
        let setup = try NativeAccountSetup().command(
            .init(name: "Separate account", type: .bank, opening: Money("80", currency: .eur), date: records.day),
            spaceID: local, deviceID: identity.deviceID, instant: records.start)
        let saved = try await original.commit(setup, expectedBasis: empty.basis, at: records.start)
        let before = try await registry.read()
        let keys = NativeSyncTestKeys()
        func engine(_ ledger: SwiftDataLedgerRepository?) -> NativeSyncEngine {
            NativeSyncEngine(
                spaceID: records.space,
                services: .init(
                    ledger: ledger, transport: cloud,
                    crypto: CryptoKitSyncCrypto(), keys: keys, state: NativeSyncStateDisk(root: root),
                    device: .init(id: identity.deviceID, name: "Mac")))
        }
        let invalid = try CryptoKitSyncCrypto().newRecoveryKit(spaceID: records.space)
        await #expect(throws: NativeSyncError.wrongRecoveryKit) {
            _ = try await registry.joinSyncedBook(invalid, using: engine(nil))
        }
        #expect(try await registry.read() == before)
        let joined = try await registry.joinSyncedBook(kit, using: engine(nil))
        #expect(joined.selectedSpaceID == records.space)
        #expect(joined.books.count == 2)
        let restored = try #require(joined.books.first { $0.spaceID == records.space })
        let ledger = try SwiftDataLedgerRepository(
            storeURL: restored.ledgerURL(in: root), spaceID: records.space, localOwner: owner)
        _ = try await engine(ledger).sync()
        let copy = try await ledger.read(spaceID: records.space)
        #expect(copy.ledger.accounts == [records.account])
        let reopened = try SwiftDataLocalDataRegistry(
            rootURL: root, currentLedgerURL: url, currentSpaceID: local, owner: owner)
        #expect(try await reopened.read() == joined)
        let selection = try await reopened.prepareSelection(spaceID: local, source: copy.basis)
        #expect(try await reopened.select(selection, at: Date()).registry.selectedSpaceID == local)
        #expect(try await original.read(spaceID: local).ledger == saved.read.ledger)
    }
}
