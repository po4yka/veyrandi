import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

extension VeyrandiCLI {
    static func automation(_ book: URL) -> URL { book.appending(path: "Automation", directoryHint: .isDirectory) }

    static func grants(_ book: URL) -> NativePersonalAPIStore {
        NativePersonalAPIStore(url: automation(book).appending(path: "api-grants.json"))
    }

    struct Grant: Encodable {
        let token: String
        let grant: UUID
        let level: String
        let expires: Date
    }

    static func grant(_ arguments: [String], book: URL) throws -> Output {
        var name = "Agent"
        var level = "propose"
        var days = 30
        var rest = arguments[...]
        while let option = rest.popFirst() {
            guard let value = rest.popFirst() else { throw Failure(description: usage) }
            switch option {
            case "--name": name = value
            case "--level": level = value
            case "--days":
                guard let count = Int(value), (1...365).contains(count) else { throw Failure(description: usage) }
                days = count
            default: throw Failure(description: usage)
            }
        }
        let scopes: [String: NativePersonalAPIScope] = [
            "read": .read, "propose": .readAndPropose, "edit": .readAndEdit,
        ]
        guard let scope = scopes[level] else { throw Failure(description: usage) }
        let identity = try Book.open(book).1
        let issued = try grants(book).issue(
            name: name, scope: scope, lifetime: .days(days), book: identity.space, at: VeyrandiCLIClock.now())
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        encoder.dateEncodingStrategy = .iso8601
        let bytes = try encoder.encode(
            Grant(token: issued.token, grant: issued.grant.id, level: level, expires: issued.grant.expiresAt))
        guard let text = String(bytes: bytes, encoding: .utf8) else { throw Failure(description: "non-UTF-8 JSON") }
        return Output(text: text)
    }

    private static func server(book: URL, token: String?) async throws -> NativeAgentServer {
        let (repository, identity) = try Book.open(book)
        let proposals = NativeAgentProposalStore(
            folder: automation(book).appending(path: "Proposals"), grants: grants(book)
        ) { space in
            guard identity.spaceID == space else { return nil }
            return try await repository.read(spaceID: space).ledger
        }
        try await proposals.cleanUp(at: VeyrandiCLIClock.now())
        let access = NativeAgentAccess(store: grants(book), token: token, now: VeyrandiCLIClock.now)
        let grant: NativePersonalAPIGrant?
        do { grant = try access.grant() } catch { grant = nil }
        let context = NativeAgentBook(
            repository: repository, space: identity.spaceID, grant: grant?.id ?? UUID(), agent: grant?.name ?? "",
            device: identity.owner,
            proposals: proposals,
            today: {
                let parts = Calendar.current.dateComponents([.year, .month, .day], from: VeyrandiCLIClock.now())
                return try FinancialDate(year: parts.year ?? 0, month: parts.month ?? 0, day: parts.day ?? 0)
            }, now: VeyrandiCLIClock.now)
        return NativeAgentServer(
            version: "development", instructions: NativeAgentGuidance.instructions,
            skills: [NativeAgentGuidance.bookkeeping, NativeAgentGuidance.historyImport],
            tools: NativeAgentReadTools.tools(context) + NativeAgentWriteTools.tools(context)
                + NativeHistoryTools.tools(context)
        ) { () throws(NativeAgentRefusal) in try access.level(serving: identity.space) }
    }

    static func serve(
        book: URL, token: String?, lines: some AsyncSequence<String, any Error>, write: (Data) -> Void
    ) async throws {
        let server = try await server(book: book, token: token)
        for try await line in lines where !line.isEmpty {
            if let reply = await server.handle(Data(line.utf8)) { write(reply + Data("\n".utf8)) }
        }
    }
}
