import CryptoKit
import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeAgentChange {
    let operations: [LedgerCommandOperation]
    let expected: [ExpectedLedgerRevision]
    let detailed: Bool
    let events: [EntityID<LedgerEvent>]
    let entities: Int
    let allowedDuplicates: Set<UUID>

    static let none = NativeAgentChange(operations: [], expected: [], detailed: false, events: [])

    init(
        operations: [LedgerCommandOperation], expected: [ExpectedLedgerRevision], detailed: Bool,
        events: [EntityID<LedgerEvent>], entities: Int? = nil, allowedDuplicates: Set<UUID> = []
    ) {
        self.operations = operations
        self.expected = expected
        self.detailed = detailed
        self.events = events
        self.entities = entities ?? events.count
        self.allowedDuplicates = allowedDuplicates
    }

    init(_ command: LedgerCommand, events: [EntityID<LedgerEvent>]) {
        self.init(
            operations: command.operations, expected: command.identity.expectedRevisions,
            detailed: command.detailedHistory, events: events)
    }
}

struct NativeAgentWrite {
    static let reasonLimit = 200
    static let attempts = 3

    let book: NativeAgentBook
    let tool: String
    let level: NativeAgentLevel

    private struct Request {
        let operation: UUID
        let reason: String
        let preview: Bool
        let digest: String
    }

    typealias Build = @Sendable (FinancialEngineRead, UUID, Date) throws(NativeAgentToolError) -> NativeAgentChange

    func run(_ arguments: NativeAgentJSON, build: @escaping Build) async throws(NativeAgentToolError)
        -> NativeAgentJSON
    {
        let request = try request(arguments)
        let files = NativeAgentOperationFiles(book: book)
        if request.preview { return try await execute(request, files: files, build: build) }
        do {
            return try await NativeAgentFileLock.withLock(at: files.lockURL) {
                try await execute(request, files: files, build: build)
            }
        } catch let error as NativeAgentToolError {
            throw error
        } catch {
            throw NativeAgentToolError(.unavailable, "The book could not start the write.")
        }
    }

    private func execute(_ request: Request, files: NativeAgentOperationFiles, build: Build)
        async throws(NativeAgentToolError) -> NativeAgentJSON
    {
        for _ in 0..<Self.attempts {
            let read = try await book.read()
            if let earlier = try replay(request, in: read.ledger, files: files) { return earlier }
            let instant = book.now()
            if let proposal = try await book.proposals.find(request.operation, at: instant) {
                return try proposalResponse(proposal, request)
            }
            let change = try build(read, request.operation, instant)
            guard !change.operations.isEmpty else {
                if request.preview {
                    return try NativeAgentWritePreview.result(
                        operation: request.operation, book: read.ledger, events: [], targets: [], today: book.day())
                }
                try files.record(.init(grant: book.grant, digest: request.digest), for: request.operation)
                return emptyResponse(request, status: "unchanged")
            }
            try requireCapacity(change.entities)
            let draft = try command(change, request)
            let next = try applied(draft, to: read.ledger, at: instant)
            let count = max(change.entities, NativeAgentWritePolicy.affected(next.result))
            try requireCapacity(count)
            if request.preview {
                return try NativeAgentWritePreview.result(
                    operation: request.operation, book: next.book, events: change.events,
                    targets: NativeAgentWritePreview.targets(of: next, for: tool), today: book.day())
            }
            let review = try await requiresReview(count, in: read.ledger, at: instant)
            let receipt = try receipt(request, events: change.events, in: next.book)
            let command = try command(change, request, receipt: receipt)
            if review { return try await propose(command, request, change, at: instant) }
            do {
                _ = try await book.repository.commit(command, expectedBasis: read.basis, at: instant)
            } catch DomainValidationError.conflict { continue } catch {
                throw NativeAgentToolError(.unavailable, "The book could not save the change.")
            }
            book.changed()
            return try receipt.response(status: "committed", operation: request.operation)
        }
        throw NativeAgentToolError(.conflict, "The book changed during the write. Send the same call again.")
    }

    private func request(_ arguments: NativeAgentJSON) throws(NativeAgentToolError) -> Request {
        guard let operation = try NativeAgentValue.uuid(arguments, "operationId") else {
            throw NativeAgentToolError(.invalid, "The field operationId is a new UUID.", items: ["operationId"])
        }
        let reason = arguments["reason"]?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !reason.isEmpty, reason.count <= Self.reasonLimit else {
            throw NativeAgentToolError(
                .invalid, "The field reason holds 1 to \(Self.reasonLimit) characters.", items: ["reason"])
        }
        var content = arguments
        if case .object(var fields) = arguments {
            fields["preview"] = nil
            content = .object(fields)
        }
        let bytes: Data
        do {
            bytes = try content.encoded()
        } catch {
            throw NativeAgentToolError(.invalid, "The arguments could not be encoded.")
        }
        let digest = SHA256.hash(data: Data("\(tool)\n".utf8) + bytes).map { String(format: "%02x", $0) }.joined()
        return Request(
            operation: operation, reason: reason, preview: arguments["preview"] == true, digest: digest)
    }

    private func replay(_ request: Request, in ledger: LedgerBook, files: NativeAgentOperationFiles)
        throws(NativeAgentToolError) -> NativeAgentJSON?
    {
        guard !ledger.execution.purgedOperationIDs.contains(request.operation) else {
            throw NativeAgentToolError(
                .conflict, "The book no longer holds this operationId. Use a new operationId.",
                items: ["operationId"])
        }
        if let prior = ledger.receipt(for: request.operation) {
            guard prior.command.identity.payloadDigest == request.digest, let receipt = prior.command.agentReceipt,
                receipt.grantID == book.grant
            else { throw Self.identifierConflict }
            return try receipt.response(status: "replayed", operation: request.operation)
        }
        guard let unchanged = try files.unchanged(request.operation) else { return nil }
        guard unchanged.digest == request.digest, unchanged.grant == book.grant else { throw Self.identifierConflict }
        return emptyResponse(request, status: "replayed")
    }

    private static var identifierConflict: NativeAgentToolError {
        NativeAgentToolError(.conflict, "A different call already used this operationId.", items: ["operationId"])
    }

    private func emptyResponse(_ request: Request, status: String) -> NativeAgentJSON {
        ["status": .string(status), "operation": NativeAgentValue.id(request.operation), "records": []]
    }

    private func command(_ change: NativeAgentChange, _ request: Request, receipt: LedgerAgentReceipt? = nil)
        throws(NativeAgentToolError) -> LedgerCommand
    {
        do {
            return try LedgerCommand(
                identity: .init(
                    operationID: request.operation, payloadDigest: request.digest,
                    expectedRevisions: change.expected),
                operations: change.operations, authorDeviceID: book.device, detailedHistory: change.detailed,
                reason: "Agent \(book.agent): \(request.reason)", agentReceipt: receipt)
        } catch {
            throw NativeAgentToolError(.invalid, "The book does not accept this change: \(error).")
        }
    }

    private func applied(_ command: LedgerCommand, to ledger: LedgerBook, at instant: Date)
        throws(NativeAgentToolError) -> LedgerCommandApplication
    {
        do {
            return try ledger.applying(command, at: instant)
        } catch DomainValidationError.conflict {
            throw NativeAgentToolError(.conflict, "An entity of this change has a different revision. Read it again.")
        } catch {
            throw NativeAgentToolError(.invalid, "The book does not accept this change: \(error).")
        }
    }

    private func receipt(_ request: Request, events: [EntityID<LedgerEvent>], in ledger: LedgerBook)
        throws(NativeAgentToolError) -> LedgerAgentReceipt
    {
        do {
            return try LedgerAgentReceipt(
                grant: book.grant, operation: request.operation, events: events, ledger: ledger)
        } catch {
            throw NativeAgentToolError(.unavailable, "The result of the write could not be recorded.")
        }
    }
}

extension NativeAgentWrite {
    private func requireCapacity(_ entities: Int) throws(NativeAgentToolError) {
        guard entities <= NativeAgentWritePolicy.entityLimit else {
            throw NativeAgentToolError(
                .invalid, "One call changes at most \(NativeAgentWritePolicy.entityLimit) entities.")
        }
    }

    private func requiresReview(_ count: Int, in ledger: LedgerBook, at instant: Date)
        async throws(NativeAgentToolError) -> Bool
    {
        let proposals = try await book.proposals.all(at: instant)
        var reviewed: [UUID: Date] = [:]
        for proposal in proposals where proposal.grant == book.grant { reviewed[proposal.id] = proposal.createdAt }
        let policy = NativeAgentWritePolicy(grant: book.grant, ledger: ledger, proposals: reviewed, at: instant)
        switch policy.decision(for: level, entities: count) {
        case .forbidden:
            throw NativeAgentToolError(.forbidden, "The grant does not allow writes.")
        case .rateLimited(let seconds):
            throw NativeAgentToolError(
                .rate,
                "A grant makes at most \(NativeAgentWritePolicy.writesPerMinute) writes in one minute. "
                    + "Wait \(seconds) seconds.")
        case .propose: return true
        case .commit: return false
        }
    }

    private func proposalResponse(_ proposal: NativeAgentProposal, _ request: Request)
        throws(NativeAgentToolError) -> NativeAgentJSON
    {
        guard proposal.digest == request.digest, proposal.grant == book.grant, proposal.book == book.space.rawValue
        else { throw Self.identifierConflict }
        let status: String =
            switch proposal.state {
            case .waiting: "proposed"
            case .approved: "replayed"
            case .rejected: "rejected"
            }
        return try LedgerAgentReceipt.from(proposal).response(status: status, operation: request.operation)
    }

    private func propose(
        _ command: LedgerCommand, _ request: Request, _ change: NativeAgentChange, at instant: Date
    ) async throws(NativeAgentToolError) -> NativeAgentJSON {
        let bytes: Data
        do {
            bytes = try NativeLedgerJSON.encode(command)
        } catch {
            throw NativeAgentToolError(.unavailable, "The proposal could not be encoded.")
        }
        let proposal = try await book.proposals.create(
            NativeAgentProposal(
                id: request.operation, book: book.space.rawValue, grant: book.grant, agent: book.agent,
                tool: tool, reason: request.reason, digest: request.digest, createdAt: instant,
                entities: change.entities, command: bytes, allowedDuplicates: change.allowedDuplicates, state: .waiting,
                resolvedAt: nil))
        book.changed()
        return try proposalResponse(proposal, request)
    }
}
