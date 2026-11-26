public import Foundation
public import VeyrandiApplication
import VeyrandiCore

public actor NativeRelatedSyncDisk: NativeRelatedSync {
    private struct Anchor: Codable, Equatable {
        let authority: Data
        let tag: String
        let digest: Data
    }
    private struct Document: Codable {
        let operations: [UUID]
        let contents: Data
    }

    private let ledger: SwiftDataLedgerRepository
    private let transport: any NativeRelatedTransport
    private let directory: URL

    public init(ledger: SwiftDataLedgerRepository, transport: any NativeRelatedTransport) {
        self.ledger = ledger
        self.transport = transport
        directory = Self.directory(ledger.storeURL.deletingLastPathComponent(), space: ledger.spaceID)
    }

    nonisolated static func directory(_ root: URL, space: SpaceID) -> URL {
        root.appending(path: "related-sync-" + space.rawValue.uuidString, directoryHint: .isDirectory)
    }

    public func clearAnchors() throws {
        if FileManager.default.fileExists(atPath: directory.path) { try FileManager.default.removeItem(at: directory) }
    }

    public func exchange(keys: [Int: NativeSyncKey], canWriteBook: Bool, choice: NativeRelatedChoice?) async throws {
        let read = try await ledger.read(spaceID: ledger.spaceID)
        let documents = try NativeRelatedDocuments(ledger: ledger, read: read)
        let cipher = NativeRelatedCipher(space: read.ledger.spaceID, keys: keys, transport: transport)
        for object in [NativeRelatedObject.life, .attachments, .purchases, .overview] {
            try Task.checkCancellation()
            try await exchange(
                object, documents: documents, cipher: cipher, writable: canWriteBook || object.personal, choice: choice)
        }
    }

    private func exchange(
        _ object: NativeRelatedObject, documents: NativeRelatedDocuments, cipher: NativeRelatedCipher, writable: Bool,
        choice: NativeRelatedChoice?
    ) async throws {
        let local = try await documents.local(object)
        guard let key = cipher.keys[1] else { throw NativeSyncError.missingKey }
        let authority = NativeRelatedCipher.digest(key.bytes)
        let stored = try anchor(for: object, space: cipher.space)
        let anchor = stored.flatMap { $0.authority == authority ? $0 : nil }
        let bytes = try local.value.bytes
        let digest = NativeRelatedCipher.digest(bytes)
        let remote = try await transport.version(object, in: cipher.space)
        let changed = anchor.map { $0.digest != digest } ?? !local.value.isEmpty
        if let remote, remote.tag != anchor?.tag {
            let sealed = try await cipher.read(object, version: remote)
            let document = try JSONDecoder().decode(Document.self, from: sealed)
            guard Set(document.operations).isSubset(of: operations(documents.read.ledger)) else {
                throw NativeSyncError.operationConflict
            }
            let received = try documents.decode(document.contents, object: object)
            let conflict = NativeRelatedConflict(
                object: object, remoteTag: remote.tag, localDigest: digest, canPublish: writable)
            if received != local.value, changed, choice?.conflict != conflict {
                throw NativeSyncError.relatedConflict(conflict)
            }
            if !(writable && choice?.conflict == conflict && choice?.keepLocal == true) {
                if received != local.value {
                    try await requireCurrent(documents.read)
                    try await documents.install(received, replacing: local)
                }
                try remember(
                    .init(
                        authority: authority, tag: remote.tag, digest: NativeRelatedCipher.digest(try received.bytes)),
                    for: object, space: cipher.space)
                return
            }
        }
        let rotate = remote.map { $0.epoch != cipher.keys.keys.max() } ?? false
        guard writable, changed || rotate || (remote == nil && !local.value.isEmpty) else { return }
        if case .attachments(let metadata) = local.value {
            try await sendBlobs(metadata, store: documents.attachments, cipher: cipher)
        }
        try await requireCurrent(documents.read)
        let payload = Document(
            operations: operations(documents.read.ledger).sorted { $0.uuidString < $1.uuidString }, contents: bytes)
        let version = try await cipher.put(JSONEncoder().encode(payload), object, replacing: remote?.tag)
        try remember(.init(authority: authority, tag: version.tag, digest: digest), for: object, space: cipher.space)
    }

    private func sendBlobs(
        _ metadata: [NativeArchivedAttachment], store: SwiftDataAttachmentStore, cipher: NativeRelatedCipher
    ) async throws {
        for item in metadata {
            try Task.checkCancellation()
            let object = NativeRelatedObject.blob(item.attachment.id.rawValue)
            let version = try await transport.version(object, in: cipher.space)
            if let version, version.epoch == cipher.keys.keys.max() { continue }
            let body: Data
            if let version {
                body = try await cipher.read(object, version: version)
                _ = try NativeArchivedAttachment(attachment: item.attachment, content: body)
            } else {
                body = try await store.content(of: item.attachment.id)
            }
            _ = try await cipher.put(body, object, replacing: version?.tag)
        }
    }

    private func requireCurrent(_ read: FinancialEngineRead) async throws {
        guard try await ledger.read(spaceID: read.ledger.spaceID).basis == read.basis else {
            throw DomainValidationError.conflict
        }
    }

    private func operations(_ book: LedgerBook) -> Set<UUID> {
        Set(book.journal.map(\.command.identity.operationID)).union(book.execution.purgedOperationIDs)
            .union(book.execution.importedReceipts.map(\.destinationResult.id.rawValue))
    }

    private func url(_ object: NativeRelatedObject, _ space: SpaceID) -> URL {
        directory.appending(path: space.rawValue.uuidString + "-" + object.name + ".json")
    }

    private func anchor(for object: NativeRelatedObject, space: SpaceID) throws -> Anchor? {
        let file = url(object, space)
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        return try JSONDecoder().decode(Anchor.self, from: Data(contentsOf: file))
    }

    private func remember(_ anchor: Anchor, for object: NativeRelatedObject, space: SpaceID) throws {
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        try JSONEncoder().encode(anchor).write(
            to: url(object, space), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
