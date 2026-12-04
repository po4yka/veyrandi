import CryptoKit
public import Foundation

public enum NativeAutomationSealError: Error, Hashable, Sendable { case invalid, unavailable }

public struct NativeAutomationSeal: Sendable {
    public struct Generation: Sendable {
        let read: @Sendable () throws -> UInt64
        let write: @Sendable (UInt64) throws -> Void

        public init(read: @escaping @Sendable () throws -> UInt64, write: @escaping @Sendable (UInt64) throws -> Void) {
            self.read = read
            self.write = write
        }
    }

    private let key: @Sendable () throws -> Data
    private let generation: Generation?

    public init(key: @escaping @Sendable () throws -> Data, generation: Generation? = nil) {
        self.key = key
        self.generation = generation
    }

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

    public func replace(_ payload: Data, as purpose: String, write: (Data) throws -> Void) throws {
        let next = try (generation?.read() ?? 0) + 1
        try write(seal(withUnsafeBytes(of: next.bigEndian) { Data($0) } + payload, as: purpose))
        try generation?.write(next)
    }

    public func openLatest(as purpose: String, read: () throws -> Data) throws -> Data {
        let last = try generation?.read() ?? 0
        let body = try open(read(), as: purpose)
        let width = MemoryLayout<UInt64>.size
        guard body.count >= width else { throw NativeAutomationSealError.invalid }
        let found = body.prefix(width).reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
        guard found >= last else { throw NativeAutomationSealError.invalid }
        if found > last { try generation?.write(found) }
        return Data(body.dropFirst(width))
    }

    private func secret() throws -> SymmetricKey {
        let bytes = try key()
        guard bytes.count == 32 else { throw NativeAutomationSealError.unavailable }
        return SymmetricKey(data: bytes)
    }
}
