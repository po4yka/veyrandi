public import Foundation
public import VeyrandiCore

public enum NativeRelatedObject: Hashable, Sendable {
    case life
    case attachments
    case blob(UUID)
    case purchases
    case overview

    public var name: String {
        switch self {
        case .life: "life"
        case .attachments: "attachments"
        case .blob(let id): "attachment-" + id.uuidString
        case .purchases: "purchases"
        case .overview: "overview"
        }
    }

    public var personal: Bool { self == .purchases || self == .overview }
}

public struct NativeRelatedVersion: Hashable, Sendable {
    public let tag: String
    public let epoch: Int
    public init(tag: String, epoch: Int) { self.tag = tag; self.epoch = epoch }
}

public protocol NativeRelatedTransport: Sendable {
    func scoped(to salt: Data?) -> any NativeRelatedTransport
    func version(_ object: NativeRelatedObject, in space: SpaceID) async throws -> NativeRelatedVersion?
    func content(_ object: NativeRelatedObject, in space: SpaceID, version: NativeRelatedVersion) async throws -> Data
    func retireBlobs(_ ids: [UUID], in space: SpaceID, manifest: NativeRelatedVersion) async throws
        -> NativeRelatedVersion
    func put(_ bytes: Data, object: NativeRelatedObject, in space: SpaceID, epoch: Int, replacing tag: String?)
        async throws -> NativeRelatedVersion
}

public struct NativeRelatedConflict: Equatable, Sendable {
    public let object: NativeRelatedObject
    public let remoteTag: String
    public let localDigest: Data
    public let canPublish: Bool

    public init(object: NativeRelatedObject, remoteTag: String, localDigest: Data, canPublish: Bool) {
        self.object = object
        self.remoteTag = remoteTag
        self.localDigest = localDigest
        self.canPublish = canPublish
    }
}

public struct NativeRelatedChoice: Sendable {
    public let conflict: NativeRelatedConflict
    public let keepLocal: Bool
    public init(conflict: NativeRelatedConflict, keepLocal: Bool) {
        self.conflict = conflict; self.keepLocal = keepLocal
    }
}

public struct NativeRelatedCopy: Sendable {
    public let salt: Data
    public let keys: [Int: NativeSyncKey]

    public init(salt: Data, keys: [Int: NativeSyncKey]) {
        self.salt = salt
        self.keys = keys
    }
}

public protocol NativeRelatedSync: Sendable {
    func clearAnchors() async throws
    func exchange(
        keys: [Int: NativeSyncKey], salt: Data?, account: String, canWriteBook: Bool, choice: NativeRelatedChoice?
    ) async throws
    func copy(
        from source: NativeRelatedCopy, to destination: NativeRelatedCopy, uploaded: Set<UUID>, account: String
    ) async throws
}

public protocol NativeAttachmentDownloading: Sendable {
    func download(_ attachment: NativeAttachment, spaceID: SpaceID) async throws -> Data
}
