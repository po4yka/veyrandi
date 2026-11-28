public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public struct NativeAgentProposal: Codable, Hashable, Sendable, Identifiable {
    public enum State: String, Codable, Hashable, Sendable {
        case waiting, approved, rejected
    }

    public let id: UUID
    public let book: UUID
    public let grant: UUID
    public let agent: String
    public let tool: String
    public let reason: String
    public let digest: String
    public let createdAt: Date
    public let entities: Int
    public let command: Data
    public var state: State
    public var resolvedAt: Date?
}

public struct NativeAgentProposalStore: Sendable {
    public static let waitingLimit = 50
    public static let retention: TimeInterval = 7 * 86_400

    let folder: URL
    let grants: NativePersonalAPIStore

    public init(folder: URL, grants: NativePersonalAPIStore) {
        self.folder = folder
        self.grants = grants
    }

    private var lock: URL { folder.deletingLastPathComponent().appending(path: ".proposal.lock") }

    public func cleanUp(at instant: Date) async throws {
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        _ = try await all(at: instant)
    }

    public func all(at instant: Date) async throws(NativeAgentToolError) -> [NativeAgentProposal] {
        try await access { try entries(at: instant) }
    }

    public func find(_ id: UUID, at instant: Date) async throws(NativeAgentToolError) -> NativeAgentProposal? {
        try await access { try entry(id, at: instant) }
    }

    func create(_ proposal: NativeAgentProposal) async throws(NativeAgentToolError) -> NativeAgentProposal {
        try await access {
            try requireGrant(proposal, at: proposal.createdAt)
            if let prior = try entry(proposal.id, at: proposal.createdAt) {
                guard prior.grant == proposal.grant, prior.book == proposal.book, prior.digest == proposal.digest else {
                    throw NativeAgentToolError(
                        .conflict, "A different call already used this operationId.",
                        items: ["operationId"])
                }
                return prior
            }
            let waiting = try entries(at: proposal.createdAt).filter {
                $0.grant == proposal.grant && $0.state == .waiting
            }
            guard waiting.count < Self.waitingLimit else {
                throw NativeAgentToolError(.rate, "The grant has 50 proposals that wait for review.")
            }
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try save(proposal)
            return proposal
        }
    }

    public func reject(_ id: UUID, at instant: Date) async throws {
        try await NativeAgentFileLock.withLock(at: lock) {
            guard let proposal = try entry(id, at: instant), proposal.state == .waiting else {
                throw DomainValidationError.conflict
            }
            try resolve(proposal, as: .rejected, at: instant)
        }
    }

    public func revoke(grant: UUID, at instant: Date) async throws {
        try await NativeAgentFileLock.withLock(at: lock) {
            try grants.revoke(grant, at: instant)
            _ = try entries(at: instant)
        }
    }

    private func entry(_ id: UUID, at instant: Date) throws -> NativeAgentProposal? {
        let url = file(id)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        var proposal = try JSONDecoder().decode(NativeAgentProposal.self, from: Data(contentsOf: url))
        if proposal.state == .waiting, let revoked = try grants.grant(id: proposal.grant).revokedAt {
            proposal.state = .rejected
            proposal.resolvedAt = revoked
            try save(proposal)
        }
        if let resolved = proposal.resolvedAt, instant.timeIntervalSince(resolved) >= Self.retention {
            try FileManager.default.removeItem(at: url)
            return nil
        }
        return proposal
    }

    private func entries(at instant: Date) throws -> [NativeAgentProposal] {
        guard FileManager.default.fileExists(atPath: folder.path) else { return [] }
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        let ids = files.filter { $0.pathExtension == "json" }.compactMap {
            UUID(uuidString: $0.deletingPathExtension().lastPathComponent)
        }
        return try ids.compactMap { try entry($0, at: instant) }
            .sorted { ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString) }
    }

    private func requireGrant(_ proposal: NativeAgentProposal, at instant: Date) throws {
        let grant = try grants.grant(id: proposal.grant)
        guard grant.book == proposal.book, grant.revokedAt == nil, grant.expiresAt > instant,
            grant.scope == .readAndPropose || grant.scope == .readAndEdit
        else {
            throw NativeAgentToolError(.forbidden, "The grant no longer permits this proposal.")
        }
    }

    private func access<Value: Sendable>(_ body: @escaping @Sendable () throws -> Value)
        async throws(NativeAgentToolError) -> Value
    {
        do {
            return try await NativeAgentFileLock.withLock(at: lock) { try body() }
        } catch let error as NativeAgentToolError {
            throw error
        } catch {
            throw NativeAgentToolError(.unavailable, "The proposal store could not complete the request.")
        }
    }

    fileprivate func approve(
        _ id: UUID, repository: any LedgerRepository, at instant: Date
    ) async throws -> LedgerCommitAcceptance {
        try await NativeAgentFileLock.withLock(at: lock) {
            guard let proposal = try entry(id, at: instant), proposal.state == .waiting else {
                throw DomainValidationError.conflict
            }
            try requireGrant(proposal, at: instant)
            let read = try await repository.read(spaceID: SpaceID(proposal.book))
            let command = try NativeAgentProposalReview.command(of: proposal, in: read.ledger)
            let accepted = try await repository.commit(command, expectedBasis: read.basis, at: instant)
            guard case .committed = accepted.application.result.outcome else { throw DomainValidationError.conflict }
            try resolve(proposal, as: .approved, at: instant)
            return accepted
        }
    }

    private func resolve(
        _ proposal: NativeAgentProposal, as state: NativeAgentProposal.State, at instant: Date
    ) throws {
        var resolved = proposal
        resolved.state = state
        resolved.resolvedAt = instant
        try save(resolved)
    }

    private func save(_ proposal: NativeAgentProposal) throws {
        let url = file(proposal.id)
        try JSONEncoder().encode(proposal).write(to: url, options: [.atomic, .completeFileProtection])
        try exclude(url)
    }

    private func file(_ id: UUID) -> URL { folder.appending(path: "\(id.uuidString).json") }

    private func exclude(_ url: URL) throws {
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var target = url
        try target.setResourceValues(values)
    }
}

public enum NativeAgentProposalReview {
    public static func command(of proposal: NativeAgentProposal, in book: LedgerBook) throws -> LedgerCommand {
        guard proposal.book == book.spaceID.rawValue else { throw DomainValidationError.scopeMismatch }
        return try NativeLedgerJSON.decodeCommand(proposal.command, units: book.units)
    }

    public static func preview(_ proposal: NativeAgentProposal, in book: LedgerBook, at instant: Date) throws
        -> LedgerCommandApplication
    {
        try book.applying(command(of: proposal, in: book), at: instant)
    }

    public static func approve(
        _ proposal: NativeAgentProposal, store: NativeAgentProposalStore, repository: any LedgerRepository,
        at instant: Date
    ) async throws -> LedgerCommitAcceptance {
        try await store.approve(proposal.id, repository: repository, at: instant)
    }
}
