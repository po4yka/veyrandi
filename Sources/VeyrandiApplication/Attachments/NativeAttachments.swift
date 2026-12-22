import CryptoKit
public import Foundation
public import VeyrandiCore

public enum NativeAttachmentOwner: Hashable, Sendable {
    case event(EntityID<LedgerEvent>)
    case holding(EntityID<AssetPosition>)
    case goal(EntityID<SavingsGoal>)
    case ownedItem(EntityID<OwnedItem>)

    public var kind: String {
        switch self {
        case .event: "event"
        case .holding: "holding"
        case .goal: "goal"
        case .ownedItem: "ownedItem"
        }
    }
    public var rawID: UUID {
        switch self {
        case .event(let id): id.rawValue
        case .holding(let id): id.rawValue
        case .goal(let id): id.rawValue
        case .ownedItem(let id): id.rawValue
        }
    }
    public var isLedgerRecord: Bool {
        if case .ownedItem = self { false } else { true }
    }
    public init(kind: String, id: UUID) throws {
        switch kind {
        case "event": self = .event(.init(id))
        case "holding": self = .holding(.init(id))
        case "goal": self = .goal(.init(id))
        case "ownedItem": self = .ownedItem(.init(id))
        default: throw DomainValidationError.invalidValue("attachment owner")
        }
    }
}

public struct NativeAttachment: Hashable, Sendable, Identifiable {
    public let attachment: Attachment
    public let owner: NativeAttachmentOwner
    public var id: EntityID<Attachment> { attachment.id }
    public var contentType: String { attachment.descriptor.contentType }
    public var isImage: Bool { contentType.hasPrefix("image/") }
    public init(attachment: Attachment, owner: NativeAttachmentOwner) {
        self.attachment = attachment; self.owner = owner
    }
}

public enum NativeAttachmentFailure: String, Error, Hashable, Sendable {
    case tooLarge, unsupported, damaged, storeUnavailable
}

public enum NativeAttachmentContent {
    public static let byteLimit = 10 * 1024 * 1024
    public static let jpeg = "image/jpeg"
    public static let pdf = "application/pdf"
    public static let contentTypes: Set<String> = [jpeg, pdf]

    public static func descriptor(_ data: Data, contentType: String) throws -> AttachmentDescriptor {
        guard contentTypes.contains(contentType) else { throw NativeAttachmentFailure.unsupported }
        guard !data.isEmpty, data.count <= byteLimit else { throw NativeAttachmentFailure.tooLarge }
        return try AttachmentDescriptor(
            blobReference: UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased(),
            contentType: contentType, byteCount: UInt64(data.count), checksum: checksum(data))
    }

    public static func checksum(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}

public protocol NativeAttachmentArchiveReading: Sendable {
    func archivedAttachments(
        of owners: Set<NativeAttachmentOwner>, includingContent: Bool
    ) async throws -> [NativeArchivedAttachment]
}

public protocol NativeAttachmentStore: Sendable {
    func attachments(for owner: NativeAttachmentOwner) async throws -> [NativeAttachment]
    func content(of attachment: EntityID<Attachment>) async throws -> Data
    func add(
        _ data: Data, contentType: String, to owner: NativeAttachmentOwner, at instant: Date
    ) async throws -> NativeAttachment
    func remove(_ attachment: EntityID<Attachment>) async throws
}
