import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

#if os(macOS)
    import Security

    struct NativeSyncKeychainRoundTripTests {
        private let service = "dev.po4yka.veyrandi.tests.sync.\(UUID().uuidString.lowercased())"
        private let crypto = CryptoKitSyncCrypto()

        private func entered(
            _ book: SpaceID, key: NativeSyncKey, kit: NativeSyncRecoveryKit, vault: NativeSyncVault? = nil
        ) throws -> NativeSyncVault {
            var next = vault ?? NativeSyncVault(spaceID: book)
            let salt = Data((0..<32).map { _ in UInt8.random(in: 0...255) })
            next.enter(
                .init(
                    account: "account-a", salt: salt, sealed: Data(repeating: 1, count: 60), entered: Date(),
                    parentKey: try crypto.parentKey(of: kit, salt: salt)),
                key: key, kit: kit, kitMark: crypto.kitMark(of: kit))
            return next
        }

        @Test func aPendingRemovalIsSavedReadAndRemovedForItsBookOnly() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let store = NativeSyncKeychain(service: service, fileKeychain: try keychain.open())
            let book = SpaceID()
            let pending = NativeSyncPendingRemoval(
                oldSalt: Data(repeating: 3, count: 32), listed: [], unopened: 2, fromStop: true, joined: [],
                notInOther: [], newHere: [])
            #expect(try await store.pendingRemoval(spaceID: book) == nil)
            try await store.savePendingRemoval(pending, spaceID: book)
            #expect(try await store.pendingRemoval(spaceID: book) == pending)
            #expect(try await store.pendingRemoval(spaceID: SpaceID()) == nil)
            try await store.removePendingRemoval(spaceID: book)
            #expect(try await store.pendingRemoval(spaceID: book) == nil)
        }

        @Test func theItemIsWrittenReplacedAndTurnedOffForEachBook() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let store = NativeSyncKeychain(service: service, fileKeychain: try keychain.open())
            let book = SpaceID()
            let otherBook = SpaceID()
            #expect(try await store.vault(spaceID: book) == nil)
            let firstKey = try crypto.newKey()
            let firstKit = try crypto.newRecoveryKit(spaceID: book)
            try await store.write(try entered(book, key: firstKey, kit: firstKit))
            #expect(try await store.key(spaceID: book) == firstKey)
            #expect(try await store.kit(spaceID: book) == firstKit)
            #expect(try await store.key(spaceID: otherBook) == nil)
            let secondKey = try crypto.newKey()
            let secondKit = try crypto.newRecoveryKit(spaceID: book)
            try await store.write(
                try entered(book, key: secondKey, kit: secondKit, vault: try await store.vault(spaceID: book)))
            #expect(try await store.key(spaceID: book) == secondKey)
            #expect(try await store.kit(spaceID: book) == secondKit)
            #expect(try await store.vault(spaceID: book)?.kitMarks.count == 2)
            let otherKey = try crypto.newKey()
            let otherKit = try crypto.newRecoveryKit(spaceID: otherBook)
            try await store.write(try entered(otherBook, key: otherKey, kit: otherKit))
            try await store.saveGrantKey(try crypto.newGrantKey(), spaceID: book)
            try await store.remove(spaceID: book)
            #expect(try await store.key(spaceID: book) == nil)
            #expect(try await store.kit(spaceID: book) == nil)
            #expect(try await store.grantKey(spaceID: book) == nil)
            #expect(try await store.vault(spaceID: book)?.kitMarks.count == 2)
            #expect(try await store.key(spaceID: otherBook) == otherKey)
            try await store.removeVault(spaceID: book)
            #expect(try await store.vault(spaceID: book) == nil)
        }

        @Test func anotherServiceSeesNoItems() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let store = NativeSyncKeychain(service: service, fileKeychain: try keychain.open())
            let stranger = NativeSyncKeychain(service: service + ".other", fileKeychain: try keychain.open())
            let book = SpaceID()
            try await store.write(
                try entered(book, key: try crypto.newKey(), kit: try crypto.newRecoveryKit(spaceID: book)))
            #expect(try await stranger.vault(spaceID: book) == nil)
            try await stranger.removeVault(spaceID: book)
            #expect(try await store.kit(spaceID: book) != nil)
        }

        @Test func anInterruptedWriteLeavesTheOldOrTheNewItem() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let store = NativeSyncKeychain(service: service, fileKeychain: try keychain.open())
            let book = SpaceID()
            let oldKey = try crypto.newKey()
            try await store.write(try entered(book, key: oldKey, kit: try crypto.newRecoveryKit(spaceID: book)))
            let old = try #require(try await store.vault(spaceID: book))
            #expect(try await store.slots(book).map(\.slot) == [0])
            let newKey = try crypto.newKey()
            var new = try entered(book, key: newKey, kit: try crypto.newRecoveryKit(spaceID: book), vault: old)
            new = try new.written(over: old)
            try await store.writeSlot(new, slot: 1)
            #expect(try await store.slots(book).count == 2)
            #expect(try await store.key(spaceID: book) == newKey)
            #expect(try await store.vault(spaceID: book)?.leftCopies.count == 1)
            var stale = old
            stale.follow(new)
            stale = try stale.written(over: new)
            try await store.writeSlot(stale, slot: 0)
            #expect(try await store.key(spaceID: book) == oldKey)
            await #expect(throws: NativeSyncError.operationConflict) { try await store.write(new) }
            new.follow(stale)
            try await store.write(new)
            #expect(try await store.slots(book).count == 1)
            #expect(try await store.key(spaceID: book) == newKey)
        }

        @Test(arguments: [false, true])
        func anUnreadableAlternateSlotDoesNotHideTheReadableVault(wrongBook: Bool) async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let store = NativeSyncKeychain(service: service, fileKeychain: try keychain.open())
            let book = SpaceID()
            let key = try crypto.newKey()
            try await store.write(try entered(book, key: key, kit: try crypto.newRecoveryKit(spaceID: book)))
            let malformed =
                wrongBook ? try JSONEncoder().encode(NativeSyncVault(spaceID: SpaceID())) : Data("truncated".utf8)
            try insertSlot(malformed, book: book, in: keychain)
            #expect(try await store.vault(spaceID: book)?.key() == key)

            try await store.removeVault(spaceID: book)
            try insertSlot(malformed, book: book, in: keychain)
            await #expect(throws: NativeSyncError.missingKey) { try await store.vault(spaceID: book) }
        }

        private func insertSlot(_ bytes: Data, book: SpaceID, in keychain: TemporaryKeychain) throws {
            let attributes: [CFString: Any] = [
                kSecClass: kSecClassGenericPassword,
                kSecAttrService: service,
                kSecAttrAccount: book.rawValue.uuidString + ".item.1",
                kSecAttrSynchronizable: false,
                kSecUseKeychain: try keychain.open(),
                kSecValueData: bytes,
            ]
            try #require(SecItemAdd(attributes as CFDictionary, nil) == errSecSuccess)
        }

        @Test func theItemsAreNotSynchronizable() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let store = NativeSyncKeychain(service: service, fileKeychain: try keychain.open())
            let book = SpaceID()
            try await store.write(
                try entered(book, key: try crypto.newKey(), kit: try crypto.newRecoveryKit(spaceID: book)))
            #expect(try await store.vault(spaceID: book) != nil)
            #expect(await !store.isSynchronizable(book))
        }

        @Test func theGrantKeyStaysThroughAMoveAndLeavesAtSyncOff() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let store = NativeSyncKeychain(service: service, fileKeychain: try keychain.open())
            let book = SpaceID()
            let grant = try crypto.newGrantKey()
            try await store.saveGrantKey(grant, spaceID: book)
            try await store.write(
                try entered(book, key: try crypto.newKey(), kit: try crypto.newRecoveryKit(spaceID: book)))
            try await store.write(
                try entered(
                    book, key: try crypto.newKey(), kit: try crypto.newRecoveryKit(spaceID: book),
                    vault: try await store.vault(spaceID: book)))
            #expect(try await store.grantKey(spaceID: book) == grant)
            try await store.remove(spaceID: book)
            #expect(try await store.grantKey(spaceID: book) == nil)
        }
    }
#endif

struct CloudKitSyncTransportBoundaryTests {
    @Test func defaultContainerIsTheOneTheAppIsEntitledTo() throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../..").standardized
        let data = try Data(contentsOf: root.appending(path: "App/Veyrandi.entitlements"))
        let plist = try #require(
            try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        let containers = try #require(plist["com.apple.developer.icloud-container-identifiers"] as? [String])
        #expect(CloudKitSyncTransport.containerIdentifier == "iCloud.dev.po4yka.veyrandi")
        #expect(containers.contains(CloudKitSyncTransport.containerIdentifier))
    }

    @Test func bookWithSyncOffNeverOpensTheICloudContainer() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "sync-off-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let space = SpaceID()
        let keys = NativeSyncTestKeys()
        let engine = NativeSyncEngine(
            spaceID: space,
            services: .init(
                ledger: nil, transport: CloudKitSyncTransport(containerIdentifier: "iCloud.dev.po4yka.veyrandi.tests"),
                crypto: CryptoKitSyncCrypto(), keys: keys, state: NativeSyncStateDisk(root: directory)), now: Date.init)
        #expect(try await engine.status() == .off)
        #expect(try await engine.sync(at: Date(timeIntervalSince1970: 1_790_208_000)) == .off)
        #expect(try await engine.recoveryKit() == nil)
        await #expect(throws: NativeSyncError.operationConflict) {
            try await engine.versions(of: .init(operationID: UUID(), origin: .otherDevice, committedAt: .distantPast))
        }
        try await engine.disable()
        #expect(try await engine.status() == .off)
        #expect(try await keys.key(spaceID: space) == nil)
    }
}
