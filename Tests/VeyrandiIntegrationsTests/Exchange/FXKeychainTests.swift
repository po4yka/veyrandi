import Foundation
import Security
import Testing
import VeyrandiCore

@testable import VeyrandiIntegrations

private func testService() -> String { "dev.po4yka.veyrandi.tests.\(UUID().uuidString.lowercased())" }

/// Tests that do not call the Keychain. They run on macOS and on the unsigned iOS Simulator test host, which has no
/// Keychain entitlement. `FXKeychainRoundTripTests` covers the Keychain on macOS.
struct FXKeychainTests {
    @Test(arguments: ["", "has space", "line\nbreak", "naïve", String(repeating: "a", count: 513)])
    func invalidCredentialsAreRejected(_ credential: String) async throws {
        let store = try FXKeychainCredentials(service: testService())
        await #expect(throws: FXError.invalidRequest) { try await store.save(credential, for: .currencyAPI) }
    }

    @Test(arguments: ["", String(repeating: "s", count: 201)])
    func invalidServiceNamesAreRejected(_ service: String) {
        #expect(throws: FXError.invalidRequest) { try FXKeychainCredentials(service: service) }
    }

    // MARK: Credential-store errors (F169)

    @Test(arguments: [errSecInteractionNotAllowed, errSecAuthFailed, errSecDecode, errSecParam, errSecNotAvailable])
    func storeFailuresAreCredentialStoreErrors(_ status: OSStatus) {
        #expect(throws: FXError.credentialStoreUnavailable) { try FXKeychainCredentials.found(status) }
    }

    @Test func successAndMissingItemAreNotErrors() throws {
        #expect(try FXKeychainCredentials.found(errSecSuccess))
        #expect(try !FXKeychainCredentials.found(errSecItemNotFound))
    }

    @Test(arguments: [nil, Data([0xFF, 0xFE, 0xFD])])
    func damagedPayloadIsACredentialStoreError(_ data: Data?) {
        #expect(throws: FXError.credentialStoreUnavailable) { try FXKeychainCredentials.token(data) }
    }

    @Test func utf8PayloadIsReturned() throws {
        #expect(try FXKeychainCredentials.token(Data("synthetic-token".utf8)) == "synthetic-token")
    }

    // MARK: Data protection Keychain (F182)

    @Test func productionQueryUsesTheDataProtectionKeychainOnThisDeviceOnly() async throws {
        let store = try FXKeychainCredentials(service: testService())
        let (keys, dataProtection, synchronizable) = await inspectIdentity(of: store) {
            (
                Set($0.keys.map { $0 as String }), $0[kSecUseDataProtectionKeychain] as? Bool,
                $0[kSecAttrSynchronizable] as? Bool
            )
        }
        let expected: [CFString] = [
            kSecClass, kSecAttrService, kSecAttrAccount, kSecAttrSynchronizable, kSecUseDataProtectionKeychain,
        ]
        #expect(keys == Set(expected.map { $0 as String }))
        #expect(dataProtection == true)
        #expect(synchronizable == false)
        let attributes = FXKeychainCredentials.attributes(for: "synthetic-token")
        #expect(attributes[kSecAttrAccessible] as? String == kSecAttrAccessibleWhenUnlockedThisDeviceOnly as String)
    }
}

/// Reads the query of a store on its actor, because the query holds Keychain values that are not `Sendable`.
private func inspectIdentity<Result: Sendable>(
    of store: isolated FXKeychainCredentials, _ read: @Sendable ([CFString: Any]) -> Result
) -> Result {
    read(store.identity(.currencyAPI))
}

#if os(macOS)
    /// Round trips in a temporary file Keychain per test, so they never touch the login Keychain of the host user.
    /// They are inside a top-level `#if`, so the iOS semantic analysis does not look up their macOS-only helpers.
    struct FXKeychainRoundTripTests {
        private func withStore(_ body: (FXKeychainCredentials) async throws -> Void) async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            try await body(keychain.store(service: testService()))
        }

        @Test func saveReadReplaceAndRemoveRoundTrip() async throws {
            try await withStore { store in
                let read1 = try await store.credential(for: .currencyAPI)
                #expect(read1 == nil)
                try await store.save("synthetic-token-1", for: .currencyAPI)
                let read2 = try await store.credential(for: .currencyAPI)
                #expect(read2 == "synthetic-token-1")
                try await store.save("synthetic-token-2", for: .currencyAPI)
                let read3 = try await store.credential(for: .currencyAPI)
                #expect(read3 == "synthetic-token-2")
                try await store.remove(for: .currencyAPI)
                let read4 = try await store.credential(for: .currencyAPI)
                #expect(read4 == nil)
                try await store.remove(for: .currencyAPI)
            }
        }

        @Test func itemsForTwoSourcesDoNotCollide() async throws {
            try await withStore { store in
                try await store.save("token-a", for: .currencyAPI)
                try await store.save("token-b", for: .openExchangeRates)
                let read5 = try await store.credential(for: .currencyAPI)
                #expect(read5 == "token-a")
                let read6 = try await store.credential(for: .openExchangeRates)
                #expect(read6 == "token-b")
                try await store.remove(for: .currencyAPI)
                let read7 = try await store.credential(for: .openExchangeRates)
                #expect(read7 == "token-b")
            }
        }

        @Test func twoServicesDoNotCollide() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let first = try keychain.store(service: testService())
            let second = try keychain.store(service: testService())
            try await first.save("token-first", for: .currencyAPI)
            let own = try await first.credential(for: .currencyAPI)
            let other = try await second.credential(for: .currencyAPI)
            #expect(own == "token-first")
            #expect(other == nil)
        }

        @Test func storedItemIsNotSynchronized() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let service = testService()
            try await keychain.store(service: service).save("synthetic-token", for: .currencyAPI)
            let query: [CFString: Any] = [
                kSecClass: kSecClassGenericPassword, kSecAttrService: service,
                kSecAttrAccount: FXSource.currencyAPI.rawValue, kSecAttrSynchronizable: kSecAttrSynchronizableAny,
                kSecMatchSearchList: [try keychain.open()], kSecReturnAttributes: true,
                kSecMatchLimit: kSecMatchLimitOne,
            ]
            var result: CFTypeRef?
            let status = SecItemCopyMatching(query as CFDictionary, &result)
            #expect(status == errSecSuccess)
            let attributes = try #require(result as? [String: Any])
            let synchronizable = attributes[kSecAttrSynchronizable as String] as? Bool ?? false
            #expect(!synchronizable)
        }

        @Test func roundTripItemsStayOutOfTheDefaultKeychain() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let service = testService()
            let store = try keychain.store(service: service)
            try await store.save("synthetic-token", for: .currencyAPI)
            let read = try await store.credential(for: .currencyAPI)
            let query: [CFString: Any] = [
                kSecClass: kSecClassGenericPassword, kSecAttrService: service,
                kSecAttrSynchronizable: kSecAttrSynchronizableAny,
            ]
            // A host without a usable login Keychain returns another failure status; any failure means no item.
            let status = SecItemCopyMatching(query as CFDictionary, nil)
            if status == errSecSuccess { SecItemDelete(query as CFDictionary) }
            #expect(read == "synthetic-token")
            #expect(status != errSecSuccess, "the default Keychain search found the item")
        }

        @Test func aRejectedCredentialIsNotStored() async throws {
            try await withStore { store in
                await #expect(throws: FXError.invalidRequest) { try await store.save("has space", for: .currencyAPI) }
                let read = try await store.credential(for: .currencyAPI)
                #expect(read == nil)
            }
        }

        @Test func aFileKeychainStoreNamesItsKeychainInEveryQuery() async throws {
            let keychain = try TemporaryKeychain()
            defer { keychain.remove() }
            let store = try keychain.store(service: testService())
            // The closure names no macOS-only symbol: the iOS semantic analysis type-checks it.
            let (keys, searchList) = await inspectIdentity(of: store) {
                (Set($0.keys.map { $0 as String }), ($0[kSecMatchSearchList] as? [Any])?.count)
            }
            let expected: [CFString] = [
                kSecClass, kSecAttrService, kSecAttrAccount, kSecAttrSynchronizable, kSecUseKeychain,
                kSecMatchSearchList,
            ]
            #expect(keys == Set(expected.map { $0 as String }))
            #expect(searchList == 1)
        }
    }

    /// A file Keychain in a new temporary folder, created unlocked with a random password. It is not in the search
    /// list of the host user, and `remove()` deletes the Keychain with its items and then the folder.
    /// Shared with the AI key tests.
    struct TemporaryKeychain {
        private static let functions: any FileKeychainFunctions = DeprecatedFileKeychainFunctions()
        let folder: URL
        private var path: String { folder.appendingPathComponent("test.keychain-db").path }

        init() throws {
            folder = FileManager.default.temporaryDirectory
                .appendingPathComponent("veyrandi-keychain-\(UUID().uuidString.lowercased())")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            let status = Self.functions.create(path, password: UUID().uuidString)
            guard status == errSecSuccess else {
                try? FileManager.default.removeItem(at: folder)
                throw KeychainSetupError(status: status)
            }
        }

        /// A reference to the Keychain for one use. A store takes its reference with `sending`, so Swift region
        /// checking needs a separate value for each store and each query.
        func open() throws -> SecKeychain {
            var status = errSecSuccess
            guard let keychain = Self.functions.open(path, status: &status) else {
                throw KeychainSetupError(status: status)
            }
            return keychain
        }

        func store(service: String) throws -> FXKeychainCredentials {
            try FXKeychainCredentials(service: service, fileKeychain: open())
        }

        func remove() {
            if let keychain = try? open() { _ = Self.functions.delete(keychain) }
            try? FileManager.default.removeItem(at: folder)
        }
    }

    private struct KeychainSetupError: Error {
        let status: OSStatus
    }

    /// The file Keychain functions are deprecated, and the build treats warnings as errors. The witnesses are marked
    /// deprecated, and the calls go through this protocol, so no call site reports a deprecation.
    private protocol FileKeychainFunctions: Sendable {
        func create(_ path: String, password: String) -> OSStatus
        func open(_ path: String, status: inout OSStatus) -> SecKeychain?
        func delete(_ keychain: SecKeychain) -> OSStatus
    }

    private struct DeprecatedFileKeychainFunctions: FileKeychainFunctions {
        @available(macOS, deprecated: 10.10)
        func create(_ path: String, password: String) -> OSStatus {
            var keychain: SecKeychain?
            return SecKeychainCreate(path, UInt32(password.utf8.count), password, false, nil, &keychain)
        }

        @available(macOS, deprecated: 10.10)
        func open(_ path: String, status: inout OSStatus) -> SecKeychain? {
            var keychain: SecKeychain?
            status = SecKeychainOpen(path, &keychain)
            return status == errSecSuccess ? keychain : nil
        }

        @available(macOS, deprecated: 10.10)
        func delete(_ keychain: SecKeychain) -> OSStatus { SecKeychainDelete(keychain) }
    }
#endif
