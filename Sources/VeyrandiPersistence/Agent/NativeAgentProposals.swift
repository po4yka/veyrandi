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
    let allowedDuplicates: Set<UUID>
    public var state: State
    public var resolvedAt: Date?
    var approvalStarted = false
}

public struct NativeAgentProposalStore: Sendable {
    public static let retention: TimeInterval = 7 * 86_400

    let folder: URL
    let grants: NativePersonalAPIStore

    private let readBook: @Sendable (SpaceID) async throws -> LedgerBook?

    public init(
        folder: URL, grants: NativePersonalAPIStore,
        readBook: @escaping @Sendable (SpaceID) async throws -> LedgerBook?
    ) {
        self.folder = folder
        self.grants = grants
        self.readBook = readBook
    }

    private var lock: URL { folder.deletingLastPathComponent().appending(path: ".proposal.lock") }

    public func cleanUp(at instant: Date) async throws {
        guard FileManager.default.fileExists(atPath: folder.path) else { return }
        _ = try await all(at: instant)
    }

    public func all(at instant: Date) async throws(NativeAgentToolError) -> [NativeAgentProposal] {
        try await access { try await entries(at: instant) }
    }

    public func find(_ id: UUID, at instant: Date) async throws(NativeAgentToolError) -> NativeAgentProposal? {
        try await access { try await entry(id, at: instant) }
    }

    func create(_ proposal: NativeAgentProposal) async throws(NativeAgentToolError) -> NativeAgentProposal {
        try await access {
            try requireGrant(proposal, at: proposal.createdAt)
            if let prior = try await entry(proposal.id, at: proposal.createdAt) {
                guard prior.grant == proposal.grant, prior.book == proposal.book, prior.digest == proposal.digest else {
                    throw NativeAgentToolError(
                        .conflict, "A different call already used this operationId.",
                        items: ["operationId"])
                }
                return prior
            }
            let waiting = try await entries(at: proposal.createdAt).filter {
                $0.grant == proposal.grant && $0.state == .waiting
            }
            guard waiting.count < NativeAgentWritePolicy.waitingLimit else {
                throw NativeAgentToolError(
                    .rate, "The grant has \(NativeAgentWritePolicy.waitingLimit) proposals that wait for review.")
            }
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try save(proposal)
            return proposal
        }
    }

    public func reject(_ proposal: NativeAgentProposal, at instant: Date) async throws {
        try await NativeAgentFileLock.withLock(at: lock) {
            try await requireWaiting(proposal, at: instant)
            try resolve(proposal, as: .rejected, at: instant)
        }
    }

    public func revoke(grant: UUID, at instant: Date) async throws {
        try await NativeAgentFileLock.withLock(at: lock) {
            try grants.revoke(grant, at: instant)
            _ = try await entries(at: instant)
        }
    }

    private func requireWaiting(_ shown: NativeAgentProposal, at instant: Date) async throws {
        guard shown.state == .waiting, let stored = try await entry(shown.id, at: instant), stored == shown else {
            throw DomainValidationError.conflict
        }
    }

    private func entry(_ id: UUID, at instant: Date) async throws -> NativeAgentProposal? {
        let url = file(id)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let bytes = try Data(contentsOf: url)
        let stored = try JSONDecoder().decode(
            NativeAgentProposal.self, from: grants.seal?.open(bytes, as: id.uuidString) ?? bytes)
        var proposal = stored
        if proposal.approvalStarted {
            guard let book = try await readBook(SpaceID(proposal.book)), !book.execution.purgedOperationIDs.contains(id)
            else {
                try FileManager.default.removeItem(at: url)
                return nil
            }
            proposal.approvalStarted = false
            if let record = book.receipt(for: id),
                case .committed = record.result.outcome,
                try NativeLedgerJSON.encode(record.command) == proposal.command
            {
                proposal.state = .approved
                proposal.resolvedAt = record.result.metadata.createdAt
            }
        }
        if proposal.state == .waiting {
            let grant = try grants.readGrants().first { $0.id == proposal.grant }
            let end = grant.map { min($0.revokedAt ?? $0.expiresAt, $0.expiresAt) } ?? instant
            if end <= instant {
                proposal.state = .rejected
                proposal.resolvedAt = end
            }
        }
        if let resolved = proposal.resolvedAt, instant.timeIntervalSince(resolved) >= Self.retention {
            try FileManager.default.removeItem(at: url)
            return nil
        }
        if proposal != stored { try save(proposal) }
        return proposal
    }

    private func entries(at instant: Date) async throws -> [NativeAgentProposal] {
        guard FileManager.default.fileExists(atPath: folder.path) else { return [] }
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        var proposals: [NativeAgentProposal] = []
        for file in files where file.pathExtension == "json" {
            if let id = UUID(uuidString: file.deletingPathExtension().lastPathComponent),
                let proposal = try await entry(id, at: instant)
            {
                proposals.append(proposal)
            }
        }
        return proposals.sorted { ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString) }
    }

    private func requireGrant(_ proposal: NativeAgentProposal, at instant: Date) throws {
        let grant = try grants.grant(id: proposal.grant)
        guard grant.book == proposal.book, grant.revokedAt == nil, grant.expiresAt > instant,
            grant.scope == .readAndPropose || grant.scope == .readAndEdit
        else {
            throw NativeAgentToolError(.forbidden, "The grant no longer permits this proposal.")
        }
    }

    private func access<Value: Sendable>(_ body: @escaping @Sendable () async throws -> Value)
        async throws(NativeAgentToolError) -> Value
    {
        do {
            return try await NativeAgentFileLock.withLock(at: lock) { try await body() }
        } catch let error as NativeAgentToolError {
            throw error
        } catch {
            throw NativeAgentToolError(.unavailable, "The proposal store could not complete the request.")
        }
    }

    fileprivate func approve(
        _ proposal: NativeAgentProposal, repository: any LedgerRepository, at instant: Date
    ) async throws -> LedgerCommitAcceptance {
        try await NativeAgentFileLock.withLock(at: lock) {
            try await requireWaiting(proposal, at: instant)
            try requireGrant(proposal, at: instant)
            let read = try await repository.read(spaceID: SpaceID(proposal.book))
            let command = try NativeAgentProposalReview.command(of: proposal, in: read.ledger)
            var pending = proposal
            pending.approvalStarted = true
            try save(pending)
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
        let payload = try JSONEncoder().encode(proposal)
        try NativeAgentLockedAccess(folder: folder.deletingLastPathComponent()).write(
            grants.seal?.seal(payload, as: proposal.id.uuidString) ?? payload, to: url)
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
        let command = try NativeLedgerJSON.decodeCommand(proposal.command, units: book.units)
        if proposal.tool == "add_records" {
            for case .event(let event) in command.operations
            where !proposal.allowedDuplicates.contains(event.id.rawValue) {
                try requireDistinct(event, in: book)
            }
        }
        return command
    }

    private static func requireDistinct(_ event: LedgerEvent, in book: LedgerBook) throws {
        guard let principal = event.components.first(where: { $0.purpose != .fee }),
            let kind = NativeEntryKind.allCases.first(where: { $0.purpose == principal.purpose }),
            let source = event.movements.first(where: {
                $0.component.id == principal.id && (kind.isIncoming ? $0.amount.isPositive : $0.amount.isNegative)
            })
        else { throw DomainValidationError.conflict }
        var draft = NativeEntryDraft(
            spaceID: book.spaceID, date: event.dates.financialDate, kind: kind, inputLocaleIdentifier: "en_US_POSIX")
        draft.source = source.accountUnit
        draft.amountText = principal.amount.amount.canonicalString
        draft.counterparty = principal.counterparty
        if let match = NativeEntryDuplicate.match(draft, book: book) {
            throw NativeAgentToolError(
                .duplicate, "A proposed record matches a record in the book.",
                items: [NativeAgentValue.id(match.id.rawValue)])
        }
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
        try await store.approve(proposal, repository: repository, at: instant)
    }
}
