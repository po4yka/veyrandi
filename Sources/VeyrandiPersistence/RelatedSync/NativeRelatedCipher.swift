import CryptoKit
public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

struct NativeRelatedCipher {
    let space: SpaceID
    let keys: [Int: NativeSyncKey]
    let transport: any NativeRelatedTransport

    static func digest(_ bytes: Data) -> Data { Data(SHA256.hash(data: bytes)) }

    func read(_ object: NativeRelatedObject, version: NativeRelatedVersion) async throws -> Data {
        guard let key = keys[version.epoch] else { throw NativeSyncError.missingKey }
        let bytes = try await transport.content(object, in: space, version: version)
        do {
            return try AES.GCM.open(
                .init(combined: bytes), using: .init(data: key.bytes),
                authenticating: context(object, epoch: version.epoch))
        } catch { throw NativeSyncError.damaged }
    }

    func put(
        _ bytes: Data, _ object: NativeRelatedObject, replacing tag: String?
    ) async throws -> NativeRelatedVersion {
        guard let epoch = keys.keys.max(), let key = keys[epoch] else { throw NativeSyncError.missingKey }
        let sealed = try AES.GCM.seal(
            bytes, using: .init(data: key.bytes), authenticating: context(object, epoch: epoch))
        guard let combined = sealed.combined else { throw NativeSyncError.damaged }
        return try await transport.put(combined, object: object, in: space, epoch: epoch, replacing: tag)
    }

    private func context(_ object: NativeRelatedObject, epoch: Int) -> Data {
        Data("veyrandi.related.1/\(space.rawValue)/\(epoch)/\(object.name)".utf8)
    }
}

public struct NativeRelatedAttachmentSource: NativeAttachmentDownloading {
    let transport: any NativeRelatedTransport
    let keys: any NativeSyncKeyStore

    public init(transport: any NativeRelatedTransport, keys: any NativeSyncKeyStore) {
        self.transport = transport
        self.keys = keys
    }

    public func download(_ attachment: NativeAttachment, spaceID: SpaceID) async throws -> Data {
        guard attachment.attachment.metadata.spaceID == spaceID else { throw DomainValidationError.scopeMismatch }
        guard let vault = try await keys.vault(spaceID: spaceID), let first = try vault.key() else {
            throw NativeSyncError.missingKey
        }
        let ring = try vault.epochKeys().merging([1: first]) { current, _ in current }
        let transport = transport.scoped(to: vault.lastCopy?.salt)
        let object = NativeRelatedObject.blob(attachment.id.rawValue)
        guard let version = try await transport.version(object, in: spaceID) else {
            throw NativeAttachmentFailure.damaged
        }
        let bytes = try await NativeRelatedCipher(space: spaceID, keys: ring, transport: transport).read(
            object, version: version)
        _ = try NativeArchivedAttachment(attachment: attachment, content: bytes)
        return bytes
    }
}
