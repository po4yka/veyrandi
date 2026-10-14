import Foundation
import Security
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiIntegrations
import VeyrandiPersistence

#if os(macOS)
    struct DeferredTestKeychain {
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

        func store(service: String) throws -> NativeDataOperationalKeychain {
            try NativeDataOperationalKeychain(service: service, fileKeychain: open())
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
    enum DeferredDeliveryDiskError: Error { case interrupted }
    struct DeferredDiskFixture {
        let actual: DataDeliveryFixture
        let keychain: DeferredTestKeychain
        let owner: LocalIdentity
        let registry: SwiftDataLocalDataRegistry
        let crypto: CryptoKitDataOperationalProtection
        let store: SwiftDataDeferredDeliveryStore
        let prepared: NativePreparedDataDelivery
        static func make() async throws -> Self {
            let actual = try await DataDeliveryFixture.make()
            let keychain = try DeferredTestKeychain()
            let key = try keychain.store(service: "dev.po4yka.veyrandi.tests.delivery.\(UUID().uuidString)")
            let crypto = CryptoKitDataOperationalProtection(keys: key)
            let source = try #require(actual.archive.books.first?.source)
            let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic delivery owner")
            let registry = try SwiftDataLocalDataRegistry(
                rootURL: actual.root,
                currentLedgerURL: actual.root.appending(path: "ledger.sqlite"), currentSpaceID: source.basis.spaceID,
                owner: owner)
            _ = try await registry.read()
            return .init(
                actual: actual, keychain: keychain, owner: owner, registry: registry, crypto: crypto,
                store: .init(rootURL: actual.root, owner: owner, protection: crypto),
                prepared: try actual.preparation.prepare(actual.archive, format: .protectedBackup))
        }
        func dispose() { actual.dispose(); keychain.remove() }
    }
    struct RemovalFailureProtection: NativeDataOperationalProtection {
        let actual: CryptoKitDataOperationalProtection
        func seal(_ plaintext: Data, context: NativeDataOperationalContext) async throws -> Data {
            try await actual.seal(plaintext, context: context)
        }
        func open(_ ciphertext: Data, context: NativeDataOperationalContext) async throws -> Data {
            try await actual.open(ciphertext, context: context)
        }
        func removeKey(context: NativeDataOperationalContext) async throws {
            throw NativeDataOperationalProtectionError.unavailable
        }
    }
#endif
