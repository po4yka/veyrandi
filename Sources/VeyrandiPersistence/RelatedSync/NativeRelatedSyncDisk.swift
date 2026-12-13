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

    private static let objects: [NativeRelatedObject] = [.life, .attachments, .purchases, .overview]

    private let ledger: SwiftDataLedgerRepository
    private let transport: any NativeRelatedTransport
    private let directory: URL
    private var anchorGeneration = UUID()

    public init(ledger: SwiftDataLedgerRepository, transport: any NativeRelatedTransport) {
        self.ledger = ledger
        self.transport = transport
        directory = Self.directory(ledger.bookDirectory, space: ledger.spaceID)
    }

    nonisolated static func directory(_ root: URL, space: SpaceID) -> URL {
        root.appending(path: "related-sync-" + space.rawValue.uuidString, directoryHint: .isDirectory)
    }

    nonisolated static func personalOwnerFile(_ directory: URL, space: SpaceID) -> URL {
        directory.appending(path: "private-sync-owner-" + space.rawValue.uuidString)
    }

    private func requirePersonalAccount(_ account: String) throws {
        guard !account.isEmpty else { throw NativeSyncError.accountUnavailable }
        let file = Self.personalOwnerFile(ledger.bookDirectory, space: ledger.spaceID)
        let expected = NativeRelatedCipher.digest(Data(account.utf8))
        let gate = LedgerStoreGate.forStore(file)
        try gate.withLock {
            try gate.requireActive(spaceID: ledger.spaceID)
            if FileManager.default.fileExists(atPath: file.path) {
                guard try Data(contentsOf: file) == expected else { throw NativeSyncError.accountUnavailable }
            } else {
                try expected.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            }
        }
    }

    public func clearAnchors() throws {
        anchorGeneration = UUID()
        if FileManager.default.fileExists(atPath: directory.path) { try FileManager.default.removeItem(at: directory) }
    }

    public func exchange(
        keys: [Int: NativeSyncKey], salt: Data?, account: String, canWriteBook: Bool, choice: NativeRelatedChoice?
    ) async throws {
        try requirePersonalAccount(account)
        let generation = anchorGeneration
        let read = try await ledger.read(spaceID: ledger.spaceID)
        let documents = try NativeRelatedDocuments(ledger: ledger, read: read)
        let cipher = NativeRelatedCipher(space: read.ledger.spaceID, keys: keys, transport: transport.scoped(to: salt))
        for object in Self.objects {
            try Task.checkCancellation()
            try await exchange(
                object, documents: documents, cipher: cipher, write: (canWriteBook || object.personal, generation),
                choice: choice)
        }
    }

    private func exchange(
        _ object: NativeRelatedObject, documents: NativeRelatedDocuments, cipher: NativeRelatedCipher,
        write: (allowed: Bool, generation: UUID), choice: NativeRelatedChoice?
    ) async throws {
        try requireExchange(write.generation)
        let local = try await documents.local(object)
        guard let key = cipher.keys[1] else { throw NativeSyncError.missingKey }
        let authority = NativeRelatedCipher.digest(key.bytes)
        let stored = try anchor(for: object, space: cipher.space)
        let anchor = stored.flatMap { $0.authority == authority ? $0 : nil }
        let bytes = try local.value.bytes
        let digest = NativeRelatedCipher.digest(bytes)
        var remote = try await cipher.transport.version(object, in: cipher.space)
        let changed = try anchor.map { $0.digest != digest } ?? !local.value.isEmpty
        if let current = remote, current.tag != anchor?.tag {
            let sealed = try await cipher.read(object, version: current)
            let document = try JSONDecoder().decode(Document.self, from: sealed)
            guard Set(document.operations).isSubset(of: operations(documents.read.ledger)) else {
                throw NativeSyncError.operationConflict
            }
            let version =
                write.allowed
                ? try await finishRetiring(document, object: object, cipher: cipher, version: current) : current
            remote = version
            let received = try documents.decode(document.contents, object: object)
            let conflict = NativeRelatedConflict(
                object: object, remoteTag: version.tag, localDigest: digest, canPublish: write.allowed)
            if received != local.value, changed, choice?.conflict != conflict {
                throw NativeSyncError.relatedConflict(conflict)
            }
            if !(write.allowed && choice?.conflict == conflict && choice?.keepLocal == true) {
                if received != local.value {
                    try await requireCurrent(documents.read)
                    try requireExchange(write.generation)
                    try await documents.install(received, replacing: local)
                }
                try remember(
                    .init(
                        authority: authority, tag: version.tag, digest: NativeRelatedCipher.digest(document.contents)),
                    for: object, space: cipher.space, generation: write.generation)
                return
            }
        }
        let rotate = remote.map { $0.epoch != cipher.keys.keys.max() } ?? false
        guard write.allowed, try changed || rotate || (remote == nil && !local.value.isEmpty) else { return }
        let payload = Document(
            operations: operations(documents.read.ledger).sorted { $0.uuidString < $1.uuidString }, contents: bytes)
        try requireExchange(write.generation)
        let (version, published) = try await publish(
            payload, local: local, through: documents, cipher: cipher, at: (object, remote))
        try remember(
            .init(authority: authority, tag: version.tag, digest: NativeRelatedCipher.digest(published)),
            for: object, space: cipher.space, generation: write.generation)
    }

    private func publish(
        _ document: Document, local: NativeRelatedDocuments.Read, through stores: NativeRelatedDocuments,
        cipher: NativeRelatedCipher, at destination: (NativeRelatedObject, NativeRelatedVersion?)
    ) async throws -> (version: NativeRelatedVersion, contents: Data) {
        let (object, remote) = destination
        var payload = document
        if case .attachments(let metadata) = local.value {
            var prior: (listed: Set<UUID>, retiring: Set<UUID>)?
            if let remote {
                let bytes = try await cipher.read(object, version: remote)
                let document = try JSONDecoder().decode(Document.self, from: bytes)
                let rows = try JSONDecoder().decode([NativeDataAttachmentWire].self, from: document.contents)
                prior = (Set(rows.map(\.id)), document.retiring)
            }
            let kept = try await sendBlobs(
                metadata, store: stores.attachments, cipher: cipher, remoteListed: prior?.listed)
            if kept.count != metadata.count {
                try await stores.install(.attachments(kept), replacing: local)
                let contents = try NativeRelatedDocuments.Value.attachments(kept).bytes
                payload = Document(operations: payload.operations, contents: contents)
            }
            if let prior {
                payload.retiring = prior.listed.union(prior.retiring).subtracting(kept.map(\.attachment.id.rawValue))
            }
        }
        try await requireCurrent(stores.read)
        let version = try await cipher.put(JSONEncoder().encode(payload), object, replacing: remote?.tag)
        return (try await finishRetiring(payload, object: object, cipher: cipher, version: version), payload.contents)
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

    private func requireExchange(_ generation: UUID) throws {
        guard generation == anchorGeneration else { throw NativeSyncError.missingKey }
    }

    private func remember(
        _ anchor: Anchor, for object: NativeRelatedObject, space: SpaceID, generation: UUID
    ) throws {
        try requireExchange(generation)
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        try JSONEncoder().encode(anchor).write(
            to: url(object, space), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}

extension NativeRelatedSyncDisk {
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
            latest = try await cipher.transport.retireBlobs(Array(batch), in: cipher.space, manifest: latest)
            pending = pending.dropFirst(batch.count)
        }
        var complete = document
        complete.retiring = []
        return try await cipher.put(JSONEncoder().encode(complete), object, replacing: latest.tag)
    }

    private func sendBlobs(
        _ metadata: [NativeArchivedAttachment], store: SwiftDataAttachmentStore, cipher: NativeRelatedCipher,
        remoteListed: Set<UUID>?
    ) async throws -> [NativeArchivedAttachment] {
        var kept: [NativeArchivedAttachment] = []
        for item in metadata {
            try Task.checkCancellation()
            let object = NativeRelatedObject.blob(item.attachment.id.rawValue)
            let version = try await cipher.transport.version(object, in: cipher.space)
            if let version, version.epoch == cipher.keys.keys.max() {
                kept.append(item)
                continue
            }
            let body: Data
            if let version {
                body = try await cipher.read(object, version: version)
                _ = try NativeArchivedAttachment(attachment: item.attachment, content: body)
            } else if let local = try await store.localContent(of: item.attachment.id) {
                body = local
            } else if let remoteListed, !remoteListed.contains(item.attachment.id.rawValue) {
                continue
            } else {
                body = try await store.content(of: item.attachment.id)
            }
            _ = try await cipher.put(body, object, replacing: version?.tag)
            kept.append(item)
        }
        return kept
    }
}

extension NativeRelatedSyncDisk {
    public func copy(
        from source: NativeRelatedCopy, to destination: NativeRelatedCopy, uploaded: Set<UUID>, account: String
    ) async throws {
        try requirePersonalAccount(account)
        let read = try await ledger.read(spaceID: ledger.spaceID)
        guard uploaded.isSuperset(of: read.ledger.journal.map(\.command.identity.operationID)) else {
            throw NativeSyncError.operationConflict
        }
        let stores = try NativeRelatedDocuments(ledger: ledger, read: read)
        let old = NativeRelatedCipher(
            space: ledger.spaceID, keys: source.keys, transport: transport.scoped(to: source.salt))
        let next = NativeRelatedCipher(
            space: ledger.spaceID, keys: destination.keys, transport: transport.scoped(to: destination.salt))
        let operations = operations(read.ledger)
        let ordered = operations.sorted { $0.uuidString < $1.uuidString }
        for object in Self.objects {
            try Task.checkCancellation()
            let local = try await stores.local(object)
            let value = try await copyValue(
                object, local: local.value, stores: stores, from: old, operations: operations)
            let remote = try await next.transport.version(object, in: next.space)
            guard try !value.isEmpty || remote != nil else { continue }
            if case .attachments(let attachments) = value, case .attachments(let existing) = local.value {
                try await copyBodies(attachments, local: existing, store: stores.attachments, from: old, to: next)
            }
            let document = try Document(operations: ordered, contents: value.bytes)
            _ = try await next.put(JSONEncoder().encode(document), object, replacing: remote?.tag)
        }
        try await requireCurrent(read)
    }

    private func copyValue(
        _ object: NativeRelatedObject, local: NativeRelatedDocuments.Value, stores: NativeRelatedDocuments,
        from source: NativeRelatedCipher, operations: Set<UUID>
    ) async throws -> NativeRelatedDocuments.Value {
        guard let version = try await copySourceVersion(object, cipher: source) else { return local }
        let decoded = try await source.read(object, version: version)
        let document = try JSONDecoder().decode(Document.self, from: decoded)
        guard Set(document.operations).isSubset(of: operations) else { throw NativeSyncError.operationConflict }
        let remote = try stores.decode(document.contents, object: object)
        if local == remote { return local }
        let stored = try anchor(for: object, space: source.space)
        let authority = source.keys[1].map { NativeRelatedCipher.digest($0.bytes) }
        let anchor = stored.flatMap { $0.authority == authority ? $0 : nil }
        if anchor?.tag == version.tag { return local }
        let localDigest = try NativeRelatedCipher.digest(local.bytes)
        if try anchor.map({ $0.digest == localDigest }) ?? local.isEmpty { return remote }
        throw NativeSyncError.relatedConflict(
            .init(object: object, remoteTag: version.tag, localDigest: localDigest, canPublish: true))
    }

    private func copyBodies(
        _ attachments: [NativeArchivedAttachment], local: [NativeArchivedAttachment], store: SwiftDataAttachmentStore,
        from source: NativeRelatedCipher, to destination: NativeRelatedCipher
    ) async throws {
        let localAttachments = Set(local.map(\.attachment))
        for item in attachments {
            try Task.checkCancellation()
            let object = NativeRelatedObject.blob(item.attachment.id.rawValue)
            let body: Data
            if localAttachments.contains(item.attachment),
                let bytes = try await store.localContent(of: item.attachment.id)
            {
                body = bytes
            } else if let version = try await copySourceVersion(object, cipher: source) {
                body = try await source.read(object, version: version)
            } else {
                throw NativeAttachmentFailure.storeUnavailable
            }
            _ = try NativeArchivedAttachment(attachment: item.attachment, content: body)
            let previous = try await destination.transport.version(object, in: destination.space)
            _ = try await destination.put(body, object, replacing: previous?.tag)
        }
    }

    private func copySourceVersion(
        _ object: NativeRelatedObject, cipher: NativeRelatedCipher
    ) async throws -> NativeRelatedVersion? {
        do {
            return try await cipher.transport.version(object, in: cipher.space)
        } catch NativeSyncError.cloudCopyRemoved {
            return nil
        }
    }
}
