public import Foundation
public import VeyrandiCore

extension NativeSyncEngine {
    func seal(_ command: NativeSyncCommand, key: NativeSyncKey, epoch: Int) throws -> NativeSyncEnvelope {
        var plaintext = Data()
        withUnsafeBytes(of: command.order.bigEndian) { plaintext.append(contentsOf: $0) }
        withUnsafeBytes(of: command.committedAt.timeIntervalSinceReferenceDate.bitPattern.bigEndian) {
            plaintext.append(contentsOf: $0)
        }
        plaintext.append(command.payload)
        let header = NativeSyncHeader(spaceID: spaceID, objectID: command.operationID, epoch: epoch)
        return try services.crypto.seal(plaintext, header: header, key: key)
    }

    func open(_ envelope: NativeSyncEnvelope, ring: [Int: NativeSyncKey]) -> NativeSyncCommand? {
        guard envelope.header.spaceID == spaceID, envelope.header.format == NativeSyncHeader.format,
            let key = ring[envelope.header.epoch]
        else { return nil }
        let plaintext: Data
        do {
            plaintext = try services.crypto.open(envelope, key: key)
        } catch {
            NativeFailureLog.record("Sync envelope opening", error)
            return nil
        }
        guard plaintext.count > 16 else { return nil }
        let order = plaintext.prefix(8).reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
        let bits = plaintext.dropFirst(8).prefix(8).reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
        let seconds = Double(bitPattern: bits)
        guard seconds.isFinite, order <= NativeSyncCommand.maximumOrder else { return nil }
        return .init(
            operationID: envelope.header.objectID, order: order,
            committedAt: Date(timeIntervalSinceReferenceDate: seconds), payload: Data(plaintext.dropFirst(16)))
    }
}
