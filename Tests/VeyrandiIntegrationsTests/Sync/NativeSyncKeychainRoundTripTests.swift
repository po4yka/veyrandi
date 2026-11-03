import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

#if os(macOS)
    struct NativeSyncKeychainRoundTripTests {
        private let service = "dev.po4yka.veyrandi.tests.sync.\(UUID().uuidString.lowercased())"
        private let crypto = CryptoKitSyncCrypto()

        @Test func keyAndKitAreSavedReplacedAndRemovedForEachBook() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let store = NativeSyncKeychain(service: service, fileKeychain: try keychain.open())
            let book = SpaceID()
            let otherBook = SpaceID()
            #expect(try await store.key(spaceID: book) == nil)
            #expect(try await store.kit(spaceID: book) == nil)
            let firstKey = try crypto.newKey()
            let firstKit = try crypto.newRecoveryKit(spaceID: book)
            try await store.save(firstKey, kit: firstKit)
            #expect(try await store.key(spaceID: book) == firstKey)
            #expect(try await store.kit(spaceID: book) == firstKit)
            #expect(try await store.key(spaceID: otherBook) == nil)
            let secondKey = try crypto.newKey()
            let secondKit = try crypto.newRecoveryKit(spaceID: book)
            try await store.save(secondKey, kit: secondKit)
            #expect(try await store.key(spaceID: book) == secondKey)
            #expect(try await store.kit(spaceID: book) == secondKit)
            let otherKey = try crypto.newKey()
            let otherKit = try crypto.newRecoveryKit(spaceID: otherBook)
            try await store.save(otherKey, kit: otherKit)
            try await store.remove(spaceID: book)
            #expect(try await store.key(spaceID: book) == nil)
            #expect(try await store.kit(spaceID: book) == nil)
            #expect(try await store.key(spaceID: otherBook) == otherKey)
            #expect(try await store.kit(spaceID: otherBook) == otherKit)
            // Removing a book that has no items is not an error.
            try await store.remove(spaceID: book)
        }

        @Test func anotherServiceSeesNoItems() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let store = NativeSyncKeychain(service: service, fileKeychain: try keychain.open())
            let stranger = NativeSyncKeychain(service: service + ".other", fileKeychain: try keychain.open())
            let book = SpaceID()
            try await store.save(try crypto.newKey(), kit: try crypto.newRecoveryKit(spaceID: book))
            #expect(try await stranger.key(spaceID: book) == nil)
            #expect(try await stranger.kit(spaceID: book) == nil)
            try await stranger.remove(spaceID: book)
            #expect(try await store.kit(spaceID: book) != nil)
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

    /// The unsigned test host has no iCloud entitlement, so any use of the CloudKit container here would fail.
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
                crypto: CryptoKitSyncCrypto(), keys: keys, state: NativeSyncStateDisk(root: directory)))
        #expect(try await engine.status() == .off)
        #expect(try await engine.sync(at: Date(timeIntervalSince1970: 1_790_208_000)) == .off)
        #expect(try await engine.recoveryKit() == nil)
        try await engine.dismiss(.init(operationID: UUID(), origin: .otherDevice, committedAt: .distantPast))
        try await engine.disable()
        #expect(try await engine.status() == .off)
        #expect(await keys.key(spaceID: space) == nil)
    }
}
