public import Foundation
public import VeyrandiApplication
import VeyrandiCore

public struct NativeHistoryImportStore: Sendable {
    public static let callLimit = 500
    public static let rowLimit = 50_000
    public static let openLimit = 3

    let folder: URL
    let grants: NativePersonalAPIStore
    let now: @Sendable () -> Date

    private let readBook: @Sendable (SpaceID) async throws -> LedgerBook?

    public init(proposals: NativeAgentProposalStore, now: @escaping @Sendable () -> Date) {
        folder = proposals.folder.deletingLastPathComponent().appending(path: "Imports")
        grants = proposals.grants
        readBook = proposals.readBook
        self.now = now
    }

    public func revoke(_ grant: NativePersonalAPIGrant, proposals: NativeAgentProposalStore, at instant: Date)
        async throws
    {
        try await access {
            try await proposals.revoke(grant: grant.id, at: instant)
            let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
            for id in names.compactMap(UUID.init(uuidString:)) {
                guard let item = try header(id), item.grant == grant.id, item.submittedAt != nil,
                    try decision(id) == nil
                else { continue }
                try save(NativeHistoryDecision(state: .rejected, resolvedAt: instant), in: id)
            }
        }
    }

    public func all(book: UUID) async throws(NativeAgentToolError) -> [NativeHistoryContent] {
        try await access { try await current(entries(book: book)) }
    }

    public func summaries(book: UUID) async throws(NativeAgentToolError) -> [NativeHistoryContent] {
        try await access { try await current(entries(book: book, resolvedRows: false)) }
    }

    public func find(_ id: UUID) async throws(NativeAgentToolError) -> NativeHistoryContent? {
        try await access { () throws -> NativeHistoryContent? in
            guard let stored = try await content(id) else { return nil }
            return try await current([stored]).first
        }
    }

    private func current(_ stored: [NativeHistoryContent]) async throws -> [NativeHistoryContent] {
        guard let removed = stored.first(where: { $0.state == .removed }),
            let ledger = try await readBook(SpaceID(removed.header.book))
        else { return stored }
        return stored.map { $0.current(in: ledger) }
    }

    func access<Value: Sendable>(_ body: @escaping @Sendable () async throws -> Value)
        async throws(NativeAgentToolError) -> Value
    {
        do {
            return try await NativeAgentFileLock.withLock(at: folder.appending(path: ".imports.lock")) {
                try await body()
            }
        } catch let error as NativeAgentToolError {
            throw error
        } catch {
            throw NativeAgentToolError(.unavailable, "The import store could not complete the request.")
        }
    }

    func historyGrant(_ id: UUID, for book: UUID) throws -> NativePersonalAPIGrant {
        let grant: NativePersonalAPIGrant
        do { grant = try grants.grant(id: id) } catch NativePersonalAPIError.unknown {
            throw NativeAgentToolError(.forbidden, "The grant cannot submit this history.")
        }
        guard grant.book == book, [.readAndPropose, .readAndEdit].contains(grant.scope) else {
            throw NativeAgentToolError(.forbidden, "The grant cannot submit this history.")
        }
        return grant
    }

    func requireActiveGrant(_ id: UUID, for book: UUID) throws {
        let grant = try historyGrant(id, for: book)
        guard grant.revokedAt == nil, now() < grant.expiresAt else {
            throw NativeAgentToolError(.forbidden, "The grant ended before submission.")
        }
    }

    func entries(book: UUID, resolvedRows: Bool = true) async throws -> [NativeHistoryContent] {
        guard FileManager.default.fileExists(atPath: folder.path) else { return [] }
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        var items: [NativeHistoryContent] = []
        for id in names.compactMap(UUID.init(uuidString:)) {
            if let value = try await content(id, book: book, resolvedRows: resolvedRows) { items.append(value) }
        }
        return items.sorted {
            ($0.header.createdAt, $0.header.id.uuidString) < ($1.header.createdAt, $1.header.id.uuidString)
        }
    }

    func content(_ id: UUID, book: UUID? = nil, resolvedRows: Bool = true) async throws -> NativeHistoryContent? {
        guard var header = try header(id), book == nil || header.book == book else { return nil }
        let decision = try await resolvedDecision(header)
        if decision?.state == .removed { try discardPayload(&header) }
        let stages = decision == nil || resolvedRows ? try stageFiles(id) : []
        return NativeHistoryContent(
            header: header, rows: stages.flatMap(\.rows), capital: stages.flatMap(\.capital), decision: decision)
    }

    func discardPayload(_ header: inout NativeHistoryImport) throws {
        for name in ["parts", "rows"] {
            let url = directory(header.id).appending(path: name)
            if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
        }
        if !header.sources.isEmpty || !header.accounts.isEmpty || !header.categories.isEmpty {
            header.sources = []
            header.accounts = []
            header.categories = []
            try save(header)
        }
    }

    func header(_ id: UUID) throws -> NativeHistoryImport? {
        try read(NativeHistoryImport.self, at: directory(id).appending(path: "import.json"))
    }

    private func decision(_ id: UUID) throws -> NativeHistoryDecision? {
        try read(NativeHistoryDecision.self, at: directory(id).appending(path: "decision.json"))
    }

    func stageFile(_ operation: UUID, in id: UUID) throws -> NativeHistoryStageFile? {
        let url = directory(id).appending(path: "rows").appending(path: "\(operation.uuidString).json")
        return try read(NativeHistoryStageFile.self, at: url)
    }

    func save(_ header: NativeHistoryImport) throws {
        try write(header, to: directory(header.id).appending(path: "import.json"))
    }

    func save(_ stage: NativeHistoryStageFile, in id: UUID) throws {
        let url = directory(id).appending(path: "rows").appending(path: "\(stage.operation.uuidString).json")
        try write(stage, to: url)
    }

    func save(_ decision: NativeHistoryDecision, in id: UUID) throws {
        try write(decision, to: directory(id).appending(path: "decision.json"))
    }

    func save(parts: [LedgerCommand], in id: UUID) throws {
        let folder = directory(id).appending(path: "parts")
        if FileManager.default.fileExists(atPath: folder.path) { try FileManager.default.removeItem(at: folder) }
        for (index, part) in parts.enumerated() {
            try write(data: try NativeLedgerJSON.encode(part), to: partURL(index, in: id))
        }
    }

    func part(_ index: Int, in id: UUID) throws -> Data? {
        try read(at: partURL(index, in: id))
    }

    private func partURL(_ index: Int, in id: UUID) -> URL {
        directory(id).appending(path: "parts").appending(path: "\(index).json")
    }

    private func stageFiles(_ id: UUID) throws -> [NativeHistoryStageFile] {
        let rows = directory(id).appending(path: "rows")
        guard FileManager.default.fileExists(atPath: rows.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: rows, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
            .compactMap { try read(NativeHistoryStageFile.self, at: $0) }
            .sorted { ($0.createdAt, $0.operation.uuidString) < ($1.createdAt, $1.operation.uuidString) }
    }

    private func directory(_ id: UUID) -> URL { folder.appending(path: id.uuidString, directoryHint: .isDirectory) }

    private func read<Value: Decodable>(_ type: Value.Type, at url: URL) throws -> Value? {
        try read(at: url).map { try JSONDecoder().decode(type, from: $0) }
    }

    private func read(at url: URL) throws -> Data? {
        let data: Data
        do { data = try Data(contentsOf: url) } catch CocoaError.fileReadNoSuchFile { return nil }
        return try grants.seal?.open(data, as: purpose(url)) ?? data
    }

    private func purpose(_ url: URL) -> String { "history-import:" + url.standardizedFileURL.path }

    private func write(_ value: some Encodable, to url: URL) throws {
        try write(data: try JSONEncoder().encode(value), to: url)
    }

    private func write(data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let authenticated = try grants.seal?.seal(data, as: purpose(url)) ?? data
        try NativeAgentLockedAccess(folder: folder.deletingLastPathComponent()).write(authenticated, to: url)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var target = url
        try target.setResourceValues(values)
    }
}

extension NativeHistoryImportStore {
    private func resolvedDecision(_ header: NativeHistoryImport) async throws -> NativeHistoryDecision? {
        let stored = try decision(header.id)
        guard var result = stored, let operation = result.pendingRemoval else { return stored }
        guard let ledger = try await readBook(SpaceID(header.book)), ledger.spaceID.rawValue == header.book else {
            throw DomainValidationError.scopeMismatch
        }
        if let receipt = ledger.receipt(for: operation), case .committed = receipt.result.outcome {
            result = NativeHistoryDecision(state: .removed, resolvedAt: receipt.result.metadata.createdAt)
        } else if ledger.execution.purgedOperationIDs.contains(operation) {
            result = NativeHistoryDecision(state: .removed, resolvedAt: now())
        } else {
            result.pendingRemoval = nil
        }
        try save(result, in: header.id)
        return result
    }
}

extension NativeAgentBook {
    public var imports: NativeHistoryImportStore {
        NativeHistoryImportStore(proposals: proposals, now: now)
    }
}
