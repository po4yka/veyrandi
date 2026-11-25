import Foundation
import VeyrandiApplication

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
