public import Foundation
import VeyrandiCore

public struct NativeHistoryImportStore: Sendable {
    public static let callLimit = 500
    public static let rowLimit = 50_000
    public static let openLimit = 3

    let folder: URL

    public init(folder: URL) { self.folder = folder }

    public func all(book: UUID) async throws(NativeAgentToolError) -> [NativeHistoryContent] {
        try await access { try entries(book: book) }
    }

    public func summaries(book: UUID) async throws(NativeAgentToolError) -> [NativeHistoryContent] {
        try await access { try entries(book: book, resolvedRows: false) }
    }

    public func find(_ id: UUID) async throws(NativeAgentToolError) -> NativeHistoryContent? {
        try await access { try content(id) }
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

    func entries(book: UUID, resolvedRows: Bool = true) throws -> [NativeHistoryContent] {
        guard FileManager.default.fileExists(atPath: folder.path) else { return [] }
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        return try names.compactMap(UUID.init(uuidString:)).compactMap { try content($0, resolvedRows: resolvedRows) }
            .filter { $0.header.book == book }
            .sorted { ($0.header.createdAt, $0.header.id.uuidString) < ($1.header.createdAt, $1.header.id.uuidString) }
    }

    func content(_ id: UUID, resolvedRows: Bool = true) throws -> NativeHistoryContent? {
        let header = directory(id).appending(path: "import.json")
        guard FileManager.default.fileExists(atPath: header.path) else { return nil }
        let decisionURL = directory(id).appending(path: "decision.json")
        let decision =
            FileManager.default.fileExists(atPath: decisionURL.path)
            ? try JSONDecoder().decode(NativeHistoryDecision.self, from: Data(contentsOf: decisionURL)) : nil
        let stages = decision == nil || resolvedRows ? try stageFiles(id) : []
        return NativeHistoryContent(
            header: try JSONDecoder().decode(NativeHistoryImport.self, from: Data(contentsOf: header)),
            rows: stages.flatMap(\.rows), capital: stages.flatMap(\.capital), decision: decision)
    }

    func stageFile(_ operation: UUID, in id: UUID) throws -> NativeHistoryStageFile? {
        let url = directory(id).appending(path: "rows").appending(path: "\(operation.uuidString).json")
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode(NativeHistoryStageFile.self, from: Data(contentsOf: url))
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
        let url = partURL(index, in: id)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try Data(contentsOf: url)
    }

    func partCount(in id: UUID) throws -> Int {
        let folder = directory(id).appending(path: "parts")
        guard FileManager.default.fileExists(atPath: folder.path) else { return 0 }
        return try FileManager.default.contentsOfDirectory(atPath: folder.path).count { $0.hasSuffix(".json") }
    }

    private func partURL(_ index: Int, in id: UUID) -> URL {
        directory(id).appending(path: "parts").appending(path: "\(index).json")
    }

    private func stageFiles(_ id: UUID) throws -> [NativeHistoryStageFile] {
        let rows = directory(id).appending(path: "rows")
        guard FileManager.default.fileExists(atPath: rows.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: rows, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
            .map { try JSONDecoder().decode(NativeHistoryStageFile.self, from: Data(contentsOf: $0)) }
            .sorted { ($0.createdAt, $0.operation.uuidString) < ($1.createdAt, $1.operation.uuidString) }
    }

    private func directory(_ id: UUID) -> URL { folder.appending(path: id.uuidString, directoryHint: .isDirectory) }

    private func write(_ value: some Encodable, to url: URL) throws {
        try write(data: try JSONEncoder().encode(value), to: url)
    }

    private func write(data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var target = url
        try target.setResourceValues(values)
    }
}

extension NativeAgentBook {
    public var imports: NativeHistoryImportStore {
        NativeHistoryImportStore(folder: proposals.folder.deletingLastPathComponent().appending(path: "Imports"))
    }
}
