import CryptoKit
public import Foundation

public enum NativeAutomationSealError: Error, Hashable, Sendable { case invalid, unavailable }

public struct NativeAutomationSeal: Sendable {
    private let key: @Sendable () throws -> Data

    public init(key: @escaping @Sendable () throws -> Data) { self.key = key }

    public func seal(_ payload: Data, as purpose: String) throws -> Data {
        Data(HMAC<SHA256>.authenticationCode(for: Data(purpose.utf8) + payload, using: try secret())) + payload
    }

    public func open(_ file: Data, as purpose: String) throws -> Data {
        let payload = Data(file.dropFirst(SHA256.byteCount))
        guard file.count >= SHA256.byteCount,
            HMAC<SHA256>.isValidAuthenticationCode(
                file.prefix(SHA256.byteCount), authenticating: Data(purpose.utf8) + payload, using: try secret())
        else { throw NativeAutomationSealError.invalid }
        return payload
    }

    private func secret() throws -> SymmetricKey {
        let bytes = try key()
        guard bytes.count == 32 else { throw NativeAutomationSealError.unavailable }
        return SymmetricKey(data: bytes)
    }
}
