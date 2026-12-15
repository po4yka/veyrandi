import CryptoKit
import Foundation
import VeyrandiCore

struct NativeHistoryStage {
    private struct Request {
        let operation: UUID
        let target: UUID?
        let digest: String
        let input: NativeHistoryStageInput
    }

    private struct Context {
        let ledger: LedgerBook
        let today: FinancialDate
        let instant: Date
    }

    let book: NativeAgentBook

    func run(_ arguments: NativeAgentJSON) async throws(NativeAgentToolError) -> NativeAgentJSON {
        let request = try Self.request(arguments)
        let context = Context(ledger: try await book.read().ledger, today: try book.day(), instant: book.now())
        let store = book.imports
        return try await store.access { try await stage(request, context: context, store: store) }
    }

    private func stage(_ request: Request, context: Context, store: NativeHistoryImportStore) async throws
        -> NativeAgentJSON
    {
        try store.requireActiveGrant(book.grant, for: book.space.rawValue)
        let id = request.target ?? request.operation
        if let owner = try store.header(id), owner.book != book.space.rawValue || owner.grant != book.grant {
            throw NativeAgentToolError(.forbidden, "The import belongs to another book or grant.")
        }
        let all = try await store.entries(book: book.space.rawValue)
        for content in all where content.header.grant == book.grant {
            guard let prior = try store.stageFile(request.operation, in: content.header.id) else { continue }
            guard content.header.id == id, prior.digest == request.digest else {
                throw NativeAgentToolError(
                    .conflict, "A different call already used this operationId.", items: ["operationId"])
            }
            return prior.reply
        }
        let existing = try current(id, request: request, all: all, at: context.instant)
        var header = existing.header
        let rowCount = existing.rows.count + (request.input.rows?.count ?? 0)
        guard rowCount <= NativeHistoryImportStore.rowLimit else {
            throw NativeHistoryDeclaration.invalid("rows", "An import holds at most 50,000 rows.")
        }
        let others = all.filter { $0.header.id != id && ![.rejected, .removed].contains($0.state) }
        try NativeHistoryDeclaration(book: context.ledger, others: others).apply(request.input, to: &header)
        let check = NativeHistoryRowCheck(
            sheet: NativeHistorySheet(header: header, book: context.ledger), today: context.today)
        let rows = try self.rows(request.input.rows ?? [], existing: existing, header: header, check: check)
        let capital = capitalValues(request.input.capital ?? [], existing: existing, check: check)
        let total = existing.rows.count + rows.staged.count
        let reply: NativeAgentJSON = [
            "importId": NativeAgentValue.id(id), "state": "open", "rows": .array(rows.replies),
            "capital": .array(capital.replies), "total": .integer(total),
        ]
        try store.save(header)
        try store.save(
            NativeHistoryStageFile(
                operation: request.operation, digest: request.digest, createdAt: context.instant, rows: rows.staged,
                capital: capital.staged, reply: reply), in: id)
        book.changed()
        return reply
    }

    private func current(_ id: UUID, request: Request, all: [NativeHistoryContent], at instant: Date)
        throws(NativeAgentToolError) -> NativeHistoryContent
    {
        if let content = all.first(where: { $0.header.id == id }) {
            guard content.state == .open else {
                throw NativeAgentToolError(
                    .conflict, "The import is \(content.state.rawValue). Only an open import takes rows.",
                    items: ["importId"])
            }
            return content
        }
        guard request.target == nil else {
            throw NativeHistoryDeclaration.invalid("importId", "The book holds no import with this identifier.")
        }
        let waiting = all.filter { $0.header.grant == book.grant && [.open, .submitted].contains($0.state) }
        guard waiting.count < NativeHistoryImportStore.openLimit else {
            let ids = waiting.map { $0.header.id.uuidString }.joined(separator: ", ")
            throw NativeAgentToolError(
                .rate, "A grant holds at most 3 imports that wait. Ask the person to review one first: \(ids).",
                items: waiting.map { NativeAgentValue.id($0.header.id) })
        }
        let header = NativeHistoryImport(
            id: id, book: book.space.rawValue, grant: book.grant, agent: book.agent, createdAt: instant, sources: [],
            accounts: [], categories: [], submittedAt: nil)
        return NativeHistoryContent(header: header, rows: [], capital: [], decision: nil)
    }

    private func rows(
        _ inputs: [NativeHistoryStageInput.Row], existing: NativeHistoryContent, header: NativeHistoryImport,
        check: NativeHistoryRowCheck
    ) throws(NativeAgentToolError) -> (staged: [NativeHistoryRow], replies: [NativeAgentJSON]) {
        var seen = Set(existing.rows.map(\.key))
        var results: [Result<NativeHistoryRow, NativeHistoryFailure>] = []
        for input in inputs {
            do {
                let row = try check.row(input, staged: seen)
                seen.insert(row.key)
                results.append(.success(row))
            } catch {
                results.append(.failure(error))
            }
        }
        let candidates = results.compactMap { result -> NativeHistoryRow? in
            if case .success(let row) = result { row } else { nil }
        }
        let evaluation = try NativeHistoryEvaluation(
            header: header, rows: existing.rows + candidates, decision: nil, book: check.sheet.book)
        let replies = zip(inputs, results).map { input, result -> NativeAgentJSON in
            switch result {
            case .success(let row): return evaluation.json(row)
            case .failure(let failure):
                var fields = NativeHistoryEvaluation.failure(failure.field, failure.reason)
                fields["source"] = input.source.map(NativeAgentJSON.string) ?? .null
                fields["reference"] = input.reference.map(NativeAgentJSON.string) ?? .null
                return .object(fields)
            }
        }
        return (candidates.filter(evaluation.isStaged), replies)
    }

    private func capitalValues(
        _ inputs: [NativeHistoryStageInput.Capital], existing: NativeHistoryContent, check: NativeHistoryRowCheck
    ) -> (staged: [NativeHistoryCapital], replies: [NativeAgentJSON]) {
        var seen = Set(existing.capital.map(\.date))
        var staged: [NativeHistoryCapital] = []
        var replies: [NativeAgentJSON] = []
        for input in inputs {
            do {
                let value = try check.capital(input, staged: seen)
                seen.insert(value.date)
                staged.append(value)
                replies.append(["date": .string(value.date), "state": "staged"])
            } catch {
                var fields = NativeHistoryEvaluation.failure(error.field, error.reason)
                fields["date"] = input.date.map(NativeAgentJSON.string) ?? .null
                replies.append(.object(fields))
            }
        }
        return (staged, replies)
    }

    private static func request(_ arguments: NativeAgentJSON) throws(NativeAgentToolError) -> Request {
        guard let operation = try NativeAgentValue.uuid(arguments, "operationId") else {
            throw NativeAgentToolError(.invalid, "The field operationId is a new UUID.", items: ["operationId"])
        }
        let target = try NativeAgentValue.uuid(arguments, "importId")
        let bytes: Data
        let input: NativeHistoryStageInput
        do {
            bytes = try arguments.encoded()
            input = try JSONDecoder().decode(NativeHistoryStageInput.self, from: bytes)
        } catch {
            throw NativeAgentToolError(.invalid, "The arguments do not have the form of history_stage.")
        }
        guard (input.rows?.count ?? 0) <= NativeHistoryImportStore.callLimit else {
            throw NativeHistoryDeclaration.invalid("rows", "A stage call holds at most 500 rows.")
        }
        guard (input.capital?.count ?? 0) <= NativeHistoryImportStore.callLimit else {
            throw NativeHistoryDeclaration.invalid("capital", "A stage call holds at most 500 capital values.")
        }
        let digest = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
        return Request(operation: operation, target: target, digest: digest, input: input)
    }
}
