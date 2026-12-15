import Foundation
import VeyrandiApplication
import VeyrandiCore

public enum NativeHistoryTools {
    public static func tools(_ book: NativeAgentBook) -> [NativeAgentTool] {
        [stage(book), check(book), submit(book)]
    }

    private static func stage(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "history_stage", title: "Stage history rows",
            summary: "Stages records from before the opening of their account in an import that the person "
                + "reviews in Veyrandi. Declare each source before its rows. A call holds at most 500 rows. "
                + "Without importId the call starts a new import. The book does not change.",
            level: .propose, effect: .additive, input: NativeHistorySchemas.stageInput,
            output: NativeHistorySchemas.stageOutput
        ) { (arguments, _) async throws(NativeAgentToolError) in
            try await NativeHistoryStage(book: book).run(arguments)
        }
    }

    private static func check(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "history_check", title: "Check a history import",
            summary: "Returns the row count for each source and month, the totals for each category and currency, "
                + "the rows that are not included with their reasons, the months without rows, and the balance "
                + "check of each source.",
            level: .propose, effect: .read, input: NativeHistorySchemas.importInput,
            output: NativeHistorySchemas.checkOutput
        ) { (arguments, _) async throws(NativeAgentToolError) in
            let content = try await owned(arguments, book: book)
            return try NativeHistoryCheck(content, book: try await book.read().ledger).json()
        }
    }

    private static func submit(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "history_submit", title: "Submit a history import",
            summary: "Sends an import to the person for review. After the submit the import takes no rows.",
            level: .propose, effect: .additive, input: NativeHistorySchemas.importInput,
            output: NativeHistorySchemas.submitOutput
        ) { (arguments, _) async throws(NativeAgentToolError) in
            let id = try importID(arguments)
            let store = book.imports
            let instant = book.now()
            let reply = try await store.access { () throws -> NativeAgentJSON in
                try store.requireActiveGrant(book.grant, for: book.space.rawValue)
                let content = try await owned(store.content(id), book: book)
                var header = content.header
                switch content.state {
                case .submitted: break
                case .open:
                    guard !content.rows.isEmpty || !content.capital.isEmpty else {
                        throw NativeAgentToolError(.invalid, "The import holds no row or capital value.")
                    }
                    header.submittedAt = instant
                    try store.save(header)
                case .approved, .partlyAdded, .added, .rejected, .removed:
                    throw NativeAgentToolError(
                        .conflict, "The import is \(content.state.rawValue).", items: ["importId"])
                }
                return [
                    "importId": NativeAgentValue.id(id), "state": "submitted", "rows": .integer(content.rows.count),
                ]
            }
            book.changed()
            return reply
        }
    }

    private static func importID(_ arguments: NativeAgentJSON) throws(NativeAgentToolError) -> UUID {
        guard let id = try NativeAgentValue.uuid(arguments, "importId") else {
            throw NativeHistoryDeclaration.invalid("importId", "The field holds the importId of history_stage.")
        }
        return id
    }

    private static func owned(_ arguments: NativeAgentJSON, book: NativeAgentBook) async throws(NativeAgentToolError)
        -> NativeHistoryContent
    {
        try owned(try await book.imports.find(try importID(arguments)), book: book)
    }

    private static func owned(_ content: NativeHistoryContent?, book: NativeAgentBook) throws(NativeAgentToolError)
        -> NativeHistoryContent
    {
        guard let content, content.header.book == book.space.rawValue else {
            throw NativeHistoryDeclaration.invalid("importId", "The book holds no import with this identifier.")
        }
        guard content.header.grant == book.grant else {
            throw NativeAgentToolError(.forbidden, "The import belongs to another grant.")
        }
        return content
    }
}
