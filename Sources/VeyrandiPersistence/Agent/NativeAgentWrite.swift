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

    static let none = NativeAgentChange(operations: [], expected: [], detailed: false, events: [])

    init(
        operations: [LedgerCommandOperation], expected: [ExpectedLedgerRevision], detailed: Bool,
        events: [EntityID<LedgerEvent>], entities: Int? = nil
    ) {
        self.operations = operations
        self.expected = expected
        self.detailed = detailed
        self.events = events
        self.entities = entities ?? events.count
    }

    init(_ command: LedgerCommand, events: [EntityID<LedgerEvent>]) {
        self.init(
            operations: command.operations, expected: command.identity.expectedRevisions,
            detailed: command.detailedHistory, events: events)
    }
}

struct NativeAgentWrite {
    static let reviewLimit = 20
    static let entityLimit = 500
    static let writesPerMinute = 60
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

    func run(
        _ arguments: NativeAgentJSON,
        build: (FinancialEngineRead, UUID, Date) throws(NativeAgentToolError) -> NativeAgentChange
    ) async throws(NativeAgentToolError) -> NativeAgentJSON {
        let request = try request(arguments)
        for _ in 0..<Self.attempts {
            let read = try await book.read()
            if let earlier = try replay(request, in: read.ledger) { return earlier }
            if let waiting = try proposed(request, in: read.ledger) { return waiting }
            let instant = book.now()
            let change = try build(read, request.operation, instant)
            guard !change.operations.isEmpty else { return reply("unchanged", request, [], in: read.ledger) }
            guard change.entities <= Self.entityLimit else {
                throw NativeAgentToolError(.invalid, "One call changes at most \(Self.entityLimit) entities.")
            }
            let command = try command(change, request)
            let next = try applied(command, to: read.ledger, at: instant)
            if request.preview { return try preview(request, change, next) }
            try limit(in: read.ledger, at: instant)
            if level < .edit || change.entities > Self.reviewLimit {
                return try propose(command, request, change, next, at: instant)
            }
            do {
                let accepted = try await book.repository.commit(command, expectedBasis: read.basis, at: instant)
                book.changed()
                return reply("committed", request, change.events, in: accepted.read.ledger)
            } catch DomainValidationError.conflict {
                continue
            } catch {
                throw NativeAgentToolError(.unavailable, "The book could not save the change.")
            }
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
        guard let bytes = try? content.encoded() else {
            throw NativeAgentToolError(.invalid, "The arguments could not be encoded.")
        }
        let digest = SHA256.hash(data: Data("\(tool)\n".utf8) + bytes).map { String(format: "%02x", $0) }.joined()
        return Request(
            operation: operation, reason: reason, preview: arguments["preview"] == true, digest: digest)
    }

    private func replay(_ request: Request, in ledger: LedgerBook) throws(NativeAgentToolError) -> NativeAgentJSON? {
        guard !ledger.execution.purgedOperationIDs.contains(request.operation) else {
            throw NativeAgentToolError(
                .conflict, "The book no longer holds this operationId. Use a new operationId.",
                items: ["operationId"])
        }
        guard let prior = ledger.journal.first(where: { $0.command.identity.operationID == request.operation })
        else { return nil }
        guard prior.command.identity.payloadDigest == request.digest else {
            throw NativeAgentToolError(
                .conflict, "A different call already used this operationId.", items: ["operationId"])
        }
        var events: [EntityID<LedgerEvent>] = []
        if case .committed(let targets) = prior.result.outcome {
            events = targets.compactMap { if case .event(let event) = $0 { event.id } else { nil } }
        }
        return reply("replayed", request, events, in: ledger)
    }

    private func command(_ change: NativeAgentChange, _ request: Request) throws(NativeAgentToolError)
        -> LedgerCommand
    {
        do {
            return try LedgerCommand(
                identity: .init(
                    operationID: request.operation, payloadDigest: request.digest,
                    expectedRevisions: change.expected),
                operations: change.operations, authorDeviceID: book.device, detailedHistory: change.detailed,
                reason: "Agent \(book.agent): \(request.reason)")
        } catch {
            throw NativeAgentToolError(.invalid, "The book does not accept this change: \(error).")
        }
    }

    private func applied(_ command: LedgerCommand, to ledger: LedgerBook, at instant: Date)
        throws(NativeAgentToolError) -> LedgerBook
    {
        do {
            return try ledger.applying(command, at: instant).book
        } catch DomainValidationError.conflict {
            throw NativeAgentToolError(.conflict, "An entity of this change has a different revision. Read it again.")
        } catch {
            throw NativeAgentToolError(.invalid, "The book does not accept this change: \(error).")
        }
    }

    private func limit(in ledger: LedgerBook, at instant: Date) throws(NativeAgentToolError) {
        let prefix = "Agent \(book.agent): "
        let recent =
            ledger.journal.filter {
                $0.command.reason?.hasPrefix(prefix) == true
                    && instant.timeIntervalSince($0.result.metadata.createdAt) < 60
            }.map(\.result.metadata.createdAt)
            + book.proposals.all(at: instant).filter {
                $0.grant == book.grant && $0.state != .approved && instant.timeIntervalSince($0.createdAt) < 60
            }.map(\.createdAt)
        guard recent.count >= Self.writesPerMinute, let oldest = recent.min() else { return }
        let wait = max(1, Int((60 - instant.timeIntervalSince(oldest)).rounded(.up)))
        throw NativeAgentToolError(
            .rate, "A grant makes at most \(Self.writesPerMinute) writes in one minute. Wait \(wait) seconds.")
    }

    private func proposed(_ request: Request, in ledger: LedgerBook) throws(NativeAgentToolError)
        -> NativeAgentJSON?
    {
        guard let proposal = book.proposals.find(request.operation) else { return nil }
        guard proposal.digest == request.digest, proposal.grant == book.grant else {
            throw NativeAgentToolError(
                .conflict, "A different call already used this operationId.", items: ["operationId"])
        }
        return reply(proposal.state == .rejected ? "rejected" : "proposed", request, [], in: ledger)
    }

    private func propose(
        _ command: LedgerCommand, _ request: Request, _ change: NativeAgentChange, _ next: LedgerBook,
        at instant: Date
    ) throws(NativeAgentToolError) -> NativeAgentJSON {
        let waiting = book.proposals.all(at: instant).filter { $0.grant == book.grant && $0.state == .waiting }
        guard waiting.count < NativeAgentProposalStore.waitingLimit else {
            throw NativeAgentToolError(
                .rate,
                "The grant holds \(waiting.count) proposals that wait for review. "
                    + "The person must review them in Veyrandi before a new one.")
        }
        do {
            try book.proposals.create(
                NativeAgentProposal(
                    id: request.operation, book: book.space.rawValue, grant: book.grant, agent: book.agent,
                    tool: tool, reason: request.reason, digest: request.digest, createdAt: instant,
                    entities: change.entities, command: NativeLedgerJSON.encode(command), state: .waiting,
                    resolvedAt: nil))
        } catch {
            throw NativeAgentToolError(.unavailable, "The proposal could not be saved.")
        }
        book.changed()
        return reply("proposed", request, change.events, in: next)
    }

    private func preview(_ request: Request, _ change: NativeAgentChange, _ next: LedgerBook)
        throws(NativeAgentToolError) -> NativeAgentJSON
    {
        let today = try book.day()
        let balances: [LedgerUnitBalance]
        do {
            balances = try next.balances(asOf: today)
        } catch {
            throw NativeAgentToolError(.unavailable, "The balances could not be calculated.")
        }
        guard case .object(var fields) = reply("preview", request, change.events, in: next) else {
            throw NativeAgentToolError(.unavailable, "The preview could not be made.")
        }
        fields["balances"] = .array(
            next.units.map { unit in
                NativeAgentReadTools.balance(
                    of: unit, in: next, basis: balances.first { $0.unit.id == unit.id }?.basis)
            })
        return .object(fields)
    }

    private func reply(
        _ status: String, _ request: Request, _ events: [EntityID<LedgerEvent>], in ledger: LedgerBook
    ) -> NativeAgentJSON {
        let rows = NativeAgentRecordRows(ledger)
        let chosen = Set(events)
        var fields: [String: NativeAgentJSON] = [
            "status": .string(status), "operation": NativeAgentValue.id(request.operation),
            "records": .array(ledger.events.filter { chosen.contains($0.id) }.map(rows.row)),
        ]
        if let group = ledger.trash.first(where: { $0.group.removalCommand.id.rawValue == request.operation }) {
            fields["trashGroup"] = NativeAgentValue.id(group.group.id.rawValue)
        }
        return .object(fields)
    }
}
