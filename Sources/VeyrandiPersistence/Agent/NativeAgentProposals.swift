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

    public init(folder: URL) { self.folder = folder }

    public func all(at instant: Date) -> [NativeAgentProposal] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.compactMap { try? JSONDecoder().decode(NativeAgentProposal.self, from: Data(contentsOf: $0)) }
            .filter { proposal in
                proposal.resolvedAt.map { instant.timeIntervalSince($0) < Self.retention } ?? true
            }
            .sorted { ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString) }
    }

    public func find(_ id: UUID) -> NativeAgentProposal? {
        try? JSONDecoder().decode(NativeAgentProposal.self, from: Data(contentsOf: file(id)))
    }

    func create(_ proposal: NativeAgentProposal) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let target = file(proposal.id)
        try JSONEncoder().encode(proposal).write(to: target, options: [.withoutOverwriting, .completeFileProtection])
        try exclude(target)
    }

    public func resolve(_ id: UUID, as state: NativeAgentProposal.State, at instant: Date) throws {
        guard var proposal = find(id), proposal.state == .waiting, state != .waiting else {
            throw DomainValidationError.conflict
        }
        proposal.state = state
        proposal.resolvedAt = instant
        let target = file(id)
        try JSONEncoder().encode(proposal).write(to: target, options: [.atomic, .completeFileProtection])
        try exclude(target)
    }

    public func reject(grant: UUID, at instant: Date) throws {
        for proposal in all(at: instant) where proposal.grant == grant && proposal.state == .waiting {
            try resolve(proposal.id, as: .rejected, at: instant)
        }
    }

    public func prune(at instant: Date) throws {
        let kept = Set(all(at: instant).map(\.id))
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for url in files {
            guard let proposal = try? JSONDecoder().decode(NativeAgentProposal.self, from: Data(contentsOf: url)),
                !kept.contains(proposal.id)
            else { continue }
            try FileManager.default.removeItem(at: url)
        }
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
        guard store.find(proposal.id)?.state == .waiting else { throw DomainValidationError.conflict }
        let read = try await repository.read(spaceID: SpaceID(proposal.book))
        let accepted = try await repository.commit(
            command(of: proposal, in: read.ledger), expectedBasis: read.basis, at: instant)
        try store.resolve(proposal.id, as: .approved, at: instant)
        return accepted
    }
}
