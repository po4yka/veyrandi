import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiMCP
import VeyrandiPersistence

@main
struct VeyrandiCLI {
    static let usage = """
        usage: veyrandi read [--book DIR]
               veyrandi commit [--book DIR] < command.json
               veyrandi capture [--book DIR] <text>
               veyrandi grant [--book DIR] [--name NAME] [--level read|propose|edit] [--days N]
               veyrandi mcp [--book DIR]
        The book folder is --book, then VEYRANDI_BOOK, then .local-output/veyrandi-book.
        mcp serves the Model Context Protocol on stdin and stdout with the token of VEYRANDI_AGENT_TOKEN.
        """

    struct Output {
        var text: String
        var note: String?
    }

    struct Failure: Error, CustomStringConvertible {
        let description: String
    }

    static func main() async {
        _ = signal(SIGPIPE, SIG_IGN)
        do {
            var arguments = Array(CommandLine.arguments.dropFirst())
            let book = try folder(&arguments)
            if arguments == ["mcp"] {
                let agent = try await server(
                    book: book, token: ProcessInfo.processInfo.environment[NativeAgentAccess.tokenVariable])
                do {
                    try await agent.serve()
                } catch {
                    throw Failure(description: "Agent transport failed.")
                }
                return
            }
            let output = try await run(arguments, book: book) {
                try FileHandle.standardInput.readToEnd() ?? Data()
            }
            if let note = output.note { try FileHandle.standardError.write(contentsOf: Data("\(note)\n".utf8)) }
            try FileHandle.standardOutput.write(contentsOf: Data("\(output.text)\n".utf8))
        } catch {
            do { try FileHandle.standardError.write(contentsOf: Data("error: \(error)\n".utf8)) } catch {
                NativeFailureLog.record("CLI diagnostic write", error)
            }
            exit(1)
        }
    }

    static func run(_ arguments: [String], input: () throws -> Data) async throws -> Output {
        var rest = arguments
        let book = try folder(&rest)
        return try await run(rest, book: book, input: input)
    }

    private static func run(_ rest: [String], book: URL, input: () throws -> Data) async throws -> Output {
        if let verb = rest.first, verb == "read" || verb == "commit", rest.count > 1 {
            throw Failure(description: usage)
        }
        switch rest.first {
        case "read":
            let (repository, identity) = try Book.open(book)
            return try Output(text: json(NativeLedgerJSON.encode(await repository.read(spaceID: identity.spaceID))))
        case "commit":
            let (repository, identity) = try Book.open(book)
            let before = try await repository.read(spaceID: identity.spaceID)
            let command = try NativeLedgerJSON.decodeCommand(input(), units: before.ledger.units)
            let accepted = try await repository.commit(command, expectedBasis: before.basis, at: VeyrandiCLIClock.now())
            guard case .committed = accepted.application.result.outcome else {
                throw Failure(description: "\(accepted.application.result.outcome)")
            }
            return try Output(
                text: json(NativeLedgerJSON.encode(accepted.read)),
                note: accepted.application.replayed ? "replayed \(command.identity.operationID)" : nil)
        case "grant":
            return try grant(Array(rest.dropFirst()), book: book)
        case "capture":
            let input = try NativeCaptureInput(
                source: .text, text: rest.dropFirst().joined(separator: " "), today: today(),
                localeIdentifier: Locale.current.identifier)
            return try Output(text: json(Capture(NativeCaptureParser.parse(input))))
        default:
            throw Failure(description: usage)
        }
    }

    static func folder(_ rest: inout [String]) throws -> URL {
        var folder = ProcessInfo.processInfo.environment["VEYRANDI_BOOK"] ?? ".local-output/veyrandi-book"
        let index = rest.first == "--book" ? 0 : (rest.dropFirst().first == "--book" ? 1 : nil)
        if let index {
            guard rest.indices.contains(index + 1) else { throw Failure(description: usage) }
            folder = rest[index + 1]
            rest.removeSubrange(index...index + 1)
        }
        guard !folder.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw Failure(description: usage)
        }
        return URL(filePath: folder, directoryHint: .isDirectory)
    }

    static func today() throws -> FinancialDate {
        guard let day = try DomainTimeZone.day(of: VeyrandiCLIClock.now(), in: .current) else {
            throw DomainValidationError.invalidValue("financial date")
        }
        return day
    }

    private static func json(_ bytes: Data) throws -> String {
        guard let text = String(data: bytes, encoding: .utf8) else { throw Failure(description: "non-UTF-8 JSON") }
        return text
    }

    private static func json(_ value: some Encodable) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        return try json(encoder.encode(value))
    }
}

struct Book: Codable {
    let space: UUID
    let owner: UUID
    var spaceID: SpaceID { SpaceID(space) }

    static func open(_ folder: URL, serving space: UUID? = nil) throws -> (SwiftDataLedgerRepository, Book) {
        if let space {
            let identity = try JSONDecoder().decode(
                Book.self, from: Data(contentsOf: folder.appending(path: "identity.json")))
            guard identity.space == space,
                FileManager.default.fileExists(atPath: folder.appending(path: "ledger.sqlite").path)
            else { throw NativeAgentRefusal(reason: "book-absent") }
            return try (repository(folder, book: identity), identity)
        }
        try FileManager.default.createDirectory(
            at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let identityURL = folder.appending(path: "identity.json")
        var failure: NSError?
        var identity: Result<Book, any Error>?
        NSFileCoordinator().coordinate(writingItemAt: identityURL, options: .forMerging, error: &failure) { url in
            identity = Result {
                if FileManager.default.fileExists(atPath: url.path) {
                    return try JSONDecoder().decode(Book.self, from: Data(contentsOf: url))
                }
                guard !FileManager.default.fileExists(atPath: folder.appending(path: "ledger.sqlite").path) else {
                    throw DomainValidationError.invalidState("local store identity missing")
                }
                let book = Book(space: UUID(), owner: UUID())
                try JSONEncoder().encode(book).write(to: url, options: .atomic)
                try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
                return book
            }
        }
        if let failure { throw failure }
        guard let identity else { throw LedgerPersistenceError.invalidArchive }
        let book = try identity.get()
        return try (repository(folder, book: book), book)
    }

    private static func repository(_ folder: URL, book: Book) throws -> SwiftDataLedgerRepository {
        try SwiftDataLedgerRepository(
            storeURL: folder.appending(path: "ledger.sqlite"), spaceID: book.spaceID,
            localOwner: LocalIdentity(id: .init(book.owner), displayName: "Local owner"), clock: VeyrandiCLIClock.now)
    }
}

struct Capture: Encodable {
    struct Item: Encodable {
        let kind: String
        let name: String
        let amount: String?
        let currency: String?
        let date: FinancialDate?
        let quote: String
        let category: String?
        let repeats: String?
        let issues: [String]
    }

    let items: [Item]
    let notUnderstood: [String]

    init(_ result: NativeCaptureResult) {
        items = result.items.map {
            Item(
                kind: $0.kind.rawValue, name: $0.name, amount: $0.amount?.canonicalString, currency: $0.currencyCode,
                date: $0.date, quote: $0.quote, category: $0.categoryHint, repeats: $0.repeatRule?.rawValue,
                issues: $0.issues.map(\.rawValue))
        }
        notUnderstood = result.notUnderstood
    }
}
