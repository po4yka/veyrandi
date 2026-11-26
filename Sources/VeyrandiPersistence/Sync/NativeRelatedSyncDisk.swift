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
        var retiring: Set<UUID> = []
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

    nonisolated static func personalOwnerFile(_ directory: URL, space: SpaceID) -> URL {
        directory.appending(path: "private-sync-owner-" + space.rawValue.uuidString)
    }

    private func requirePersonalAccount(_ account: String) throws {
        guard !account.isEmpty else { throw NativeSyncError.accountUnavailable }
        let file = Self.personalOwnerFile(ledger.storeURL.deletingLastPathComponent(), space: ledger.spaceID)
        let expected = NativeRelatedCipher.digest(Data(account.utf8))
        let gate = LedgerStoreGate.forStore(file)
        try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: ledger.spaceID)
            if FileManager.default.fileExists(atPath: file.path) {
                guard try Data(contentsOf: file) == expected else { throw NativeSyncError.accountUnavailable }
            } else {
                try expected.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            }
        }
    }

    public func clearAnchors() throws {
        if FileManager.default.fileExists(atPath: directory.path) { try FileManager.default.removeItem(at: directory) }
    }

    public func exchange(
        keys: [Int: NativeSyncKey], account: String, canWriteBook: Bool, choice: NativeRelatedChoice?
    ) async throws {
        try requirePersonalAccount(account)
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
        var remote = try await transport.version(object, in: cipher.space)
        let changed = anchor.map { $0.digest != digest } ?? !local.value.isEmpty
        if let current = remote, current.tag != anchor?.tag {
            let sealed = try await cipher.read(object, version: current)
            let document = try JSONDecoder().decode(Document.self, from: sealed)
            guard Set(document.operations).isSubset(of: operations(documents.read.ledger)) else {
                throw NativeSyncError.operationConflict
            }
            let version =
                writable
                ? try await finishRetiring(document, object: object, cipher: cipher, version: current) : current
            remote = version
            let received = try documents.decode(document.contents, object: object)
            let conflict = NativeRelatedConflict(
                object: object, remoteTag: version.tag, localDigest: digest, canPublish: writable)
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
                        authority: authority, tag: version.tag, digest: NativeRelatedCipher.digest(document.contents)),
                    for: object, space: cipher.space)
                return
            }
        }
        let rotate = remote.map { $0.epoch != cipher.keys.keys.max() } ?? false
        guard writable, changed || rotate || (remote == nil && !local.value.isEmpty) else { return }
        let payload = Document(
            operations: operations(documents.read.ledger).sorted { $0.uuidString < $1.uuidString }, contents: bytes)
        let version = try await publish(
            payload, local: local.value, through: documents, cipher: cipher,
            at: (object, remote))
        try remember(.init(authority: authority, tag: version.tag, digest: digest), for: object, space: cipher.space)
    }

    private func publish(
        _ document: Document, local: NativeRelatedDocuments.Value, through stores: NativeRelatedDocuments,
        cipher: NativeRelatedCipher, at destination: (NativeRelatedObject, NativeRelatedVersion?)
    ) async throws -> NativeRelatedVersion {
        let (object, remote) = destination
        var payload = document
        if case .attachments(let metadata) = local {
            if let remote {
                let bytes = try await cipher.read(object, version: remote)
                let prior = try JSONDecoder().decode(Document.self, from: bytes)
                let rows = try JSONDecoder().decode([NativeDataAttachmentWire].self, from: prior.contents)
                payload.retiring = Set(rows.map(\.id)).union(prior.retiring).subtracting(
                    metadata.map(\.attachment.id.rawValue))
            }
            try await sendBlobs(metadata, store: stores.attachments, cipher: cipher)
        }
        try await requireCurrent(stores.read)
        let version = try await cipher.put(JSONEncoder().encode(payload), object, replacing: remote?.tag)
        return try await finishRetiring(payload, object: object, cipher: cipher, version: version)
    }

    private func finishRetiring(
        _ document: Document, object: NativeRelatedObject, cipher: NativeRelatedCipher, version: NativeRelatedVersion
    ) async throws -> NativeRelatedVersion {
        guard !document.retiring.isEmpty else { return version }
        let rows = try JSONDecoder().decode([NativeDataAttachmentWire].self, from: document.contents)
        guard object == .attachments, document.retiring.isDisjoint(with: rows.map(\.id)) else {
            throw NativeSyncError.damaged
        }
        var pending = Array(document.retiring).sorted { $0.uuidString < $1.uuidString }[...]
        var latest = version
        while !pending.isEmpty {
            try Task.checkCancellation()
            let batch = pending.prefix(100)
            latest = try await transport.retireBlobs(Array(batch), in: cipher.space, manifest: latest)
            pending = pending.dropFirst(batch.count)
        }
        var complete = document
        complete.retiring = []
        return try await cipher.put(JSONEncoder().encode(complete), object, replacing: latest.tag)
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
