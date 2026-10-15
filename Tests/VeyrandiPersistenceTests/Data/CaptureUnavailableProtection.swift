import Foundation
import VeyrandiApplication

/// Empty actual delivery storage needs no key. These tests do not claim ciphertext or Keychain success.
struct CaptureUnavailableProtection: NativeDataOperationalProtection {
    func seal(_ plaintext: Data, context: NativeDataOperationalContext) async throws -> Data {
        throw NativeDataOperationalProtectionError.unavailable
    }
    func open(_ ciphertext: Data, context: NativeDataOperationalContext) async throws -> Data {
        throw NativeDataOperationalProtectionError.unavailable
    }
    func removeKey(context: NativeDataOperationalContext) async throws {
        throw NativeDataOperationalProtectionError.unavailable
    }
}
