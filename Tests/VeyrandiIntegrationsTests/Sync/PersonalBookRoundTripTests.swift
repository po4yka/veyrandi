import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
@testable import VeyrandiPersistence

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
        _ = try await cloud.upload(envelopes, salt: nil, spaceID: records.space)
        for device in [origin, joining] {
            let read = try await device.ledger.read(spaceID: device.space)
            let store = try SwiftDataLedgerRepository(
                storeURL: device.directory.appending(path: "ledger.sqlite"), spaceID: device.space,
                localOwner: LocalIdentity(id: read.basis.principal, displayName: "Synthetic device owner"),
                clock: Date.init)
            let reopened = NativeSyncEngine(
                spaceID: device.space,
                services: .init(
                    ledger: store, transport: cloud, crypto: CryptoKitSyncCrypto(), keys: device.keys,
                    state: device.state, device: .init(id: device.deviceID)), now: Date.init)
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
        let original = try SwiftDataLedgerRepository(storeURL: url, spaceID: local, localOwner: owner, clock: Date.init)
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
                    device: .init(id: identity.deviceID, name: "Mac")), now: Date.init)
        }
        let invalid = try CryptoKitSyncCrypto().newRecoveryKit(spaceID: records.space)
        await #expect(throws: NativeSyncError.wrongRecoveryKit) {
            _ = try await registry.joinSyncedBook(invalid, using: engine(nil), now: Date.init)
        }
        #expect(try await registry.read() == before)
        let joined = try await registry.joinSyncedBook(kit, using: engine(nil), now: Date.init)
        #expect(joined.selectedSpaceID == records.space)
        #expect(joined.books.count == 2)
        let restored = try #require(joined.books.first { $0.spaceID == records.space })
        let ledger = try SwiftDataLedgerRepository(
            storeURL: restored.ledgerURL(in: root), spaceID: records.space, localOwner: owner, clock: Date.init)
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

extension PersonalBookRoundTripTests {
    @Test func lifeRecordLinksKeepComponentsWithTheirEventThroughStorageSyncAndRestore() async throws {
        let records = try NativeSyncRecords(), cloud = NativeSyncTestCloud()
        let transport = NativeRelatedTestTransport(storage: .init(), account: "owner")
        let owner = try NativeSyncTestDevice(space: records.space, cloud: cloud, relatedTransport: transport)
        let peer = try NativeSyncTestDevice(space: records.space, cloud: cloud, relatedTransport: transport)
        defer { owner.remove(); peer.remove() }
        let first = try records.expense("7"), second = try records.expense("12")
        try await owner.commit(records.setup + [.event(first), .event(second)], at: records.start)
        let read = try await owner.ledger.read(spaceID: owner.space)
        let stores = try NativeRelatedDocuments(ledger: owner.ledger, read: read)
        let part = try #require(first.components.first), otherPart = try #require(second.components.first)
        let good = NativeLifeRecordLink(event: first.id, component: part.id)
        let bad = NativeLifeRecordLink(event: first.id, component: otherPart.id)
        let paid = NativePlanPayment(event: good.event, component: good.component, amount: part.amount)
        let mistaken = NativePlanPayment(event: bad.event, component: bad.component, amount: otherPart.amount)
        let job = NativeJob(name: "Job", currency: .eur, receipts: [good, bad], createdAt: records.start)
        let plan = NativePlan(
            name: "Plan", kind: .purchase, payments: [paid, mistaken], createdAt: records.start,
            updatedAt: records.start)
        let invalid = NativeLifeBook(plans: [plan], jobs: [job])
        await #expect(throws: DomainValidationError.missingReference("related ledger record")) {
            try await stores.life.save(invalid, expectedRevision: 0)
        }
        let unbound = try SwiftDataLifeBookStore(
            storeURL: owner.directory.appending(path: NativeLocalBookStore.life.rawValue), spaceID: owner.space)
        _ = try await unbound.save(invalid, expectedRevision: 0)
        let filtered = try await stores.life.read()
        #expect(filtered.jobs.first?.receipts == [good])
        #expect(filtered.plans.first?.payments == [paid])
        #expect(filtered.plans.first?.fundingTarget == plan.fundingTarget)
        let wire = try NativeRelatedDocuments.Value.life(invalid).bytes
        #expect(try stores.decode(wire, object: .life) == .life(filtered.with(revision: 0)))

        let kit = try await owner.engine.enable()
        _ = try await owner.engine.sync()
        try await peer.engine.join(kit)
        _ = try await peer.engine.sync()
        let replica = try await NativeRelatedDocuments(ledger: peer.ledger, read: peer.ledger.read(spaceID: peer.space))
        #expect(try await replica.life.read() == filtered)

        let restored = try LedgerRestore.rebuild(read.ledger, destination: SpaceID())
        let copied = try invalid.restoring(from: owner.space, using: restored)
        let receipt = try NativeLifeRecordLink(
            event: restored.reference(for: .init(spaceID: owner.space, id: good.event)).id,
            component: restored.reference(for: .init(spaceID: owner.space, id: good.component)).id)
        #expect(copied.jobs.first?.receipts == [receipt])
        #expect(
            copied.plans.first?.payments == [
                NativePlanPayment(id: paid.id, event: receipt.event, component: receipt.component, amount: paid.amount)
            ])
        #expect(copied.plans.first?.fundingTarget == plan.fundingTarget)
    }
}
