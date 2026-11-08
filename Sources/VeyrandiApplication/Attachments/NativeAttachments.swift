import CryptoKit
public import Foundation
public import VeyrandiCore

/// The record that keeps an attachment: a ledger record, or the image of a holding or a goal.
public enum NativeAttachmentOwner: Hashable, Sendable {
    case event(EntityID<LedgerEvent>)
    case holding(EntityID<AssetPosition>)
    case goal(EntityID<SavingsGoal>)

    /// The stored kind and identity of the owner.
    public var kind: String {
        switch self {
        case .event: "event"
        case .holding: "holding"
        case .goal: "goal"
        }
    }
    public var rawID: UUID {
        switch self {
        case .event(let id): id.rawValue
        case .holding(let id): id.rawValue
        case .goal(let id): id.rawValue
        }
    }
    public init(kind: String, id: UUID) throws {
        switch kind {
        case "event": self = .event(.init(id))
        case "holding": self = .holding(.init(id))
        case "goal": self = .goal(.init(id))
        default: throw DomainValidationError.invalidValue("attachment owner")
        }
    }
}

/// A photo or a document kept with a record. It never changes the amount, the account, or the payment state.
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

/// The accepted files: photos and PDF documents up to 10 MB.
public enum NativeAttachmentContent {
    public static let byteLimit = 10 * 1024 * 1024
    /// Photos are stored as JPEG and documents as PDF; the app converts other images before it stores them.
    public static let jpeg = "image/jpeg"
    public static let pdf = "application/pdf"
    public static let contentTypes: Set<String> = [jpeg, pdf]

    /// The descriptor of new content: an opaque reference, the type, the size, and its SHA-256 checksum.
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

/// Reads the attachments of the given owners of one book. Rows of other owners are out of reach in the app.
public protocol NativeAttachmentArchiveReading: Sendable {
    /// With content, a changed body stops the read and a total over the backup limit stops it before bodies load.
    func archivedAttachments(
        of owners: Set<NativeAttachmentOwner>, includingContent: Bool
    ) async throws -> [NativeArchivedAttachment]
}

/// Attachments of one space on this device.
public protocol NativeAttachmentStore: Sendable {
    func attachments(for owner: NativeAttachmentOwner) async throws -> [NativeAttachment]
    /// The content of an attachment. A changed or missing body is reported as damaged.
    func content(of attachment: EntityID<Attachment>) async throws -> Data
    func add(
        _ data: Data, contentType: String, to owner: NativeAttachmentOwner, at instant: Date
    ) async throws -> NativeAttachment
    func remove(_ attachment: EntityID<Attachment>) async throws
}
