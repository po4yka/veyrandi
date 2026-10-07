import Foundation
import Security
import Testing
import VeyrandiCore

@testable import VeyrandiIntegrations

/// Each test uses its own service name and removes its items, so tests never share or leak Keychain state.
struct FXKeychainTests {
    private static func service() -> String { "dev.po4yka.veyrandi.tests.\(UUID().uuidString.lowercased())" }

    private func withStore(_ body: (FXKeychainCredentials) async throws -> Void) async throws {
        let store = try FXKeychainCredentials(service: Self.service(), dataProtection: false)
        do {
            try await body(store)
        } catch {
            for source in FXSource.allCases { try? await store.remove(for: source) }
            throw error
        }
        for source in FXSource.allCases { try? await store.remove(for: source) }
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
        let first = try FXKeychainCredentials(service: Self.service(), dataProtection: false)
        let second = try FXKeychainCredentials(service: Self.service(), dataProtection: false)
        try await first.save("token-first", for: .currencyAPI)
        let other = try await second.credential(for: .currencyAPI)
        try await first.remove(for: .currencyAPI)
        #expect(other == nil)
    }

    @Test func storedItemIsNotSynchronized() async throws {
        let service = Self.service()
        let store = try FXKeychainCredentials(service: service, dataProtection: false)
        try await store.save("synthetic-token", for: .currencyAPI)
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword, kSecAttrService: service,
            kSecAttrAccount: FXSource.currencyAPI.rawValue, kSecAttrSynchronizable: kSecAttrSynchronizableAny,
            kSecReturnAttributes: true, kSecMatchLimit: kSecMatchLimitOne,
        ]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        try await store.remove(for: .currencyAPI)
        #expect(status == errSecSuccess)
        let attributes = try #require(result as? [String: Any])
        let synchronizable = attributes[kSecAttrSynchronizable as String] as? Bool ?? false
        #expect(!synchronizable)
    }

    @Test(arguments: ["", "has space", "line\nbreak", "naïve", String(repeating: "a", count: 513)])
    func invalidCredentialsAreRejectedAndNotStored(_ credential: String) async throws {
        try await withStore { store in
            await #expect(throws: FXError.invalidRequest) { try await store.save(credential, for: .currencyAPI) }
            let read9 = try await store.credential(for: .currencyAPI)
            #expect(read9 == nil)
        }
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

    @Test func productionQueryUsesTheDataProtectionKeychainOnThisDeviceOnly() throws {
        let store = try FXKeychainCredentials(service: Self.service())
        let identity = store.identity(.currencyAPI)
        #expect(identity[kSecUseDataProtectionKeychain] as? Bool == true)
        #expect(identity[kSecAttrSynchronizable] as? Bool == false)
        let attributes = FXKeychainCredentials.attributes(for: "synthetic-token")
        #expect(attributes[kSecAttrAccessible] as? String == kSecAttrAccessibleWhenUnlockedThisDeviceOnly as String)
    }

    @Test func testQueryTurnsDataProtectionOff() throws {
        let store = try FXKeychainCredentials(service: Self.service(), dataProtection: false)
        #expect(store.identity(.currencyAPI)[kSecUseDataProtectionKeychain] == nil)
    }
}
