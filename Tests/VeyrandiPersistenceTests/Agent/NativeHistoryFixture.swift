import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiMCP
import VeyrandiPersistence

extension NativeAgentFixture {
    func historian(level: NativeAgentLevel = .propose) -> NativeAgentServer {
        server(
            level: level,
            tools: NativeAgentReadTools.tools(book) + NativeAgentWriteTools.tools(book)
                + NativeHistoryTools.tools(book))
    }

    @discardableResult
    func approve(
        _ id: String, excludedRows: Set<String> = [], includedRows: Set<String> = []
    ) async throws -> LedgerCommand? {
        let decision = NativeHistoryDecision(
            state: .approved, resolvedAt: Self.instant, excludedRows: excludedRows, includedRows: includedRows)
        let uuid = try #require(UUID(uuidString: id))
        let rows = try await book.imports.approve(
            uuid, decision: decision, repository: repository, device: Self.device,
            timeZone: try #require(TimeZone(identifier: "UTC")))
        try await book.imports.add(uuid, repository: repository)
        return rows
    }

    func ledger() async throws -> LedgerBook { try await repository.read(spaceID: space).ledger }

    static func source(
        _ label: String = "Bank 2024", kind: String = "statement", account: String,
        extra: [String: NativeAgentJSON] = [:]
    ) -> NativeAgentJSON {
        .object(["label": .string(label), "kind": .string(kind), "account": .string(account)].merging(extra) { $1 })
    }

    static func line(
        _ reference: String, date: String = "2024-03-10", amount: String = "12.50", account: String,
        source: String = "Bank 2024", extra: [String: NativeAgentJSON] = [:]
    ) -> NativeAgentJSON {
        let fields: [String: NativeAgentJSON] = [
            "source": .string(source), "reference": .string(reference), "date": .string(date), "kind": "expense",
            "amount": .string(amount), "currency": "EUR", "account": .string(account),
        ]
        return .object(fields.merging(extra) { $1 })
    }

    static func lines(_ count: Int, account: String, source: String = "Bank 2024") -> [NativeAgentJSON] {
        (0..<count).map { index in
            line(
                "line-\(index)", date: String(format: "2024-%02d-%02d", index / 28 % 12 + 1, index % 28 + 1),
                amount: "\(index + 1).00", account: account, source: source)
        }
    }

    static func stage(
        _ server: NativeAgentServer, _ fields: [String: NativeAgentJSON], operation: UUID = UUID()
    ) async throws -> (value: NativeAgentJSON?, failure: NativeAgentJSON?) {
        let arguments = NativeAgentJSON.object(fields.merging(["operationId": .string(operation.uuidString)]) { $1 })
        let text = try #require(String(bytes: try arguments.encoded(), encoding: .utf8))
        return try await call(server, "history_stage", text)
    }

    static func submit(_ server: NativeAgentServer, _ id: String) async throws
        -> (value: NativeAgentJSON?, failure: NativeAgentJSON?)
    {
        try await call(server, "history_submit", #"{"importId":"\#(id)"}"#)
    }

    static func check(_ server: NativeAgentServer, _ id: String) async throws -> NativeAgentJSON {
        try #require(try await call(server, "history_check", #"{"importId":"\#(id)"}"#).value)
    }
}
