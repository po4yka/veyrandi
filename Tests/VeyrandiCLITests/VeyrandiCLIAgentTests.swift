import Foundation
import Testing
import VeyrandiCore
import VeyrandiMCP
import VeyrandiPersistence

@testable import VeyrandiCLI

struct VeyrandiCLIAgentTests {
    private static let meta =
        #""_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","#
        + #""io.modelcontextprotocol/clientCapabilities":{}}"#

    private static func book() async throws -> (folder: URL, account: Account) {
        let folder = FileManager.default.temporaryDirectory.appending(path: "agent-cli-\(UUID().uuidString)")
        let (repository, identity) = try Book.open(folder)
        let metadata = try RecordMetadata(spaceID: identity.spaceID, createdAt: Date())
        let account = try Account(metadata: metadata, name: "Synthetic cash", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: identity.spaceID, id: account.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("500", currency: .eur),
            date: FinancialDate(year: 2026, month: 1, day: 1))
        let read = try await repository.read(spaceID: identity.spaceID)
        _ = try await repository.commit(
            LedgerCommand(
                identity: .init(payloadDigest: "setup"),
                operations: [.account(account), .unit(unit), .opening(opening)],
                authorDeviceID: UUID()), expectedBasis: read.basis, at: Date())
        return (folder, account)
    }

    private static func token(_ folder: URL, level: String) async throws -> String {
        let output = try await VeyrandiCLI.run(
            ["grant", "--book", folder.path, "--name", "Synthetic agent", "--level", level], input: { Data() })
        let fields = try #require(try JSONSerialization.jsonObject(with: Data(output.text.utf8)) as? [String: Any])
        return try #require(fields["token"] as? String)
    }

    private static func add(_ amount: String, note: String, account: Account, id: Int) -> String {
        #"{"jsonrpc":"2.0","id":\#(id),"method":"tools/call","params":{"name":"add_records","arguments":{"#
            + #""operationId":"\#(UUID().uuidString)","reason":"Synthetic check","records":[{"kind":"expense","#
            + #""date":"2026-03-05","amount":"\#(amount)","note":"\#(note)","#
            + #""account":"\#(account.id.rawValue.uuidString)"}]},\#(meta)}}"#
    }

    private static func search(id: Int) -> String {
        #"{"jsonrpc":"2.0","id":\#(id),"method":"tools/call","params":{"name":"search_records","arguments":{},"#
            + #"\#(meta)}}"#
    }

    private static func replies(_ folder: URL, token: String?, _ lines: [String]) async throws -> [NativeAgentJSON] {
        let server = try await VeyrandiCLI.server(book: folder, token: token)
        var output: [NativeAgentJSON] = []
        for line in lines where !line.isEmpty {
            if let reply = await server.handle(Data(line.utf8)) {
                #expect(!reply.contains(UInt8(ascii: "\n")))
                output.append(try JSONDecoder().decode(NativeAgentJSON.self, from: reply))
            }
        }
        return output
    }

    @Test func anAgentWithAnEditGrantAddsARecordThroughTheHost() async throws {
        let (folder, account) = try await Self.book()
        defer { try? FileManager.default.removeItem(at: folder) }
        let token = try await Self.token(folder, level: "edit")
        let discover = #"{"jsonrpc":"2.0","id":1,"method":"server/discover","params":{\#(Self.meta)}}"#
        let replies = try await Self.replies(
            folder, token: token,
            [discover, Self.add("12.50", note: "Synthetic market", account: account, id: 2), "", Self.search(id: 3)])
        #expect(replies.count == 3)
        #expect(replies[0]["result"]?["instructions"]?.text?.contains("overview") == true)
        #expect(replies[0]["result"]?["capabilities"]?["extensions"]?["io.modelcontextprotocol/skills"] == [:])
        #expect(replies[1]["result"]?["structuredContent"]?["status"] == "committed")
        let records = try #require(replies[2]["result"]?["structuredContent"]?["records"]?.items)
        #expect(records.count == 1)
        #expect(records.first?["note"] == "Synthetic market")
        #expect(records.first?["movements"]?.items?.first?["amount"] == "-12.5")
    }

    @Test func aRequestWithoutATokenOrWithAGrantOfAnotherBookIsRefused() async throws {
        let (folder, _) = try await Self.book()
        let (other, _) = try await Self.book()
        defer {
            try? FileManager.default.removeItem(at: folder)
            try? FileManager.default.removeItem(at: other)
        }
        let token = try await Self.token(folder, level: "read")
        let list = #"{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{\#(Self.meta)}}"#
        let absent = try await Self.replies(folder, token: nil, [list])
        #expect(absent.first?["error"]?["data"]?["reason"] == "token-absent")
        try FileManager.default.copyItem(at: VeyrandiCLI.automation(folder), to: VeyrandiCLI.automation(other))
        let foreign = try await Self.replies(other, token: token, [list])
        #expect(foreign.first?["error"]?["data"]?["reason"] == "book-absent")
        #expect(foreign.first?["result"] == nil)
        let own = try await Self.replies(folder, token: token, [list])
        let tools = try #require(own.first?["result"]?["tools"]?.items)
        let names = try tools.map { tool in try #require(tool["name"]?.text) }.sorted()
        #expect(names == ["capital", "get", "list", "overview", "parse_text", "plans", "report", "search_records"])
    }

    @Test func aMissingOrUnknownTokenDoesNotCreateABook() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let list = #"{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{\#(Self.meta)}}"#
        for (token, reason) in [(nil, "token-absent"), ("synthetic-unrecognized", "token-unknown")] {
            let responses = try await Self.replies(folder, token: token, [list])
            #expect(responses.first?["error"]?["data"]?["reason"]?.text == reason)
            #expect(!FileManager.default.fileExists(atPath: folder.path))
        }
    }

    @Test func invalidGrantOptionsFail() async throws {
        let (folder, _) = try await Self.book()
        defer { try? FileManager.default.removeItem(at: folder) }
        for options in [["--level", "owner"], ["--days", "0"], ["--name"], ["--color", "red"]] {
            await #expect(throws: VeyrandiCLI.Failure.self) {
                try await VeyrandiCLI.run(["grant", "--book", folder.path] + options, input: { Data() })
            }
        }
    }
}

#if os(macOS)
    private final class CLIAgentProductLocator {}

    extension VeyrandiCLIAgentTests {
        private struct Running {
            let process: Process
            let input: Pipe
            let output: Pipe
            let errors: Pipe
        }

        private static func process(_ folder: URL, token: String, bookFirst: Bool = false) throws -> Running {
            let process = Process(), input = Pipe(), output = Pipe(), errors = Pipe()
            let products = Bundle(for: CLIAgentProductLocator.self).bundleURL.deletingLastPathComponent()
            process.executableURL = products.appending(path: "veyrandi")
            process.arguments = bookFirst ? ["--book", folder.path, "mcp"] : ["mcp", "--book", folder.path]
            process.environment = ProcessInfo.processInfo.environment.merging(
                ["VEYRANDI_AGENT_TOKEN": token]) { _, new in new }
            process.standardInput = input
            process.standardOutput = output
            process.standardError = errors
            try process.run()
            return Running(process: process, input: input, output: output, errors: errors)
        }

        @Test func theProcessWritesOnlyProtocolLinesAndExitsWhenItsInputCloses() async throws {
            let (folder, account) = try await Self.book()
            defer { try? FileManager.default.removeItem(at: folder) }
            let token = try await Self.token(folder, level: "edit")
            let running = try Self.process(folder, token: token, bookFirst: true)
            let (process, input, output, errors) = (running.process, running.input, running.output, running.errors)
            defer { if process.isRunning { process.terminate() } }
            let lines = [
                Self.add("77.25", note: "Synthetic secret\u{2028}\u{2029}\u{85}note", account: account, id: 1),
                Self.add("12,5O", note: "Synthetic bad row", account: account, id: 2), "not json", Self.search(id: 3),
            ]
            try input.fileHandleForWriting.write(contentsOf: Data((lines.joined(separator: "\n") + "\n").utf8))
            try input.fileHandleForWriting.close()
            let written = output.fileHandleForReading.readDataToEndOfFile()
            let diagnostics = try #require(
                String(bytes: errors.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8))
            process.waitUntilExit()
            #expect(process.terminationStatus == 0)
            #expect(written.last == UInt8(ascii: "\n"))
            #expect(written.filter { $0 == UInt8(ascii: "\n") }.count == lines.count)
            let replies = try #require(String(bytes: written, encoding: .utf8)).split(separator: "\n")
            #expect(replies.count == 4)
            for reply in replies {
                let message = try JSONDecoder().decode(NativeAgentJSON.self, from: Data(reply.utf8))
                #expect(message["jsonrpc"] == "2.0")
            }
            let first = try JSONDecoder().decode(NativeAgentJSON.self, from: Data(try #require(replies.first).utf8))
            #expect(first["id"] == 1)
            #expect(first["result"]?["structuredContent"]?["status"] == "committed")
            let last = try JSONDecoder().decode(NativeAgentJSON.self, from: Data(try #require(replies.last).utf8))
            #expect(last["id"] == 3)
            let rows = try #require(last["result"]?["structuredContent"]?["records"]?.items)
            #expect(rows.count == 1)
            #expect(rows.first?["note"] == "Synthetic secret\u{2028}\u{2029}\u{85}note")
            for secret in [token, "77.25", "Synthetic secret", "Synthetic cash", "12,5O"] {
                #expect(!diagnostics.contains(secret))
            }
        }

        @Test(.timeLimit(.minutes(1))) func aClosedOutputPipeExitsWithoutASignal() async throws {
            let (folder, _) = try await Self.book()
            defer { try? FileManager.default.removeItem(at: folder) }
            let token = try await Self.token(folder, level: "read")
            let running = try Self.process(folder, token: token)
            defer { if running.process.isRunning { running.process.terminate() } }
            try running.output.fileHandleForReading.close()
            try running.input.fileHandleForWriting.write(contentsOf: Data((Self.search(id: 1) + "\n").utf8))
            try running.input.fileHandleForWriting.close()
            running.process.waitUntilExit()
            #expect(running.process.terminationReason == .exit)
            #expect(running.process.terminationStatus == 1)
        }

        @Test func twoAgentProcessesBothAddTheirRecords() async throws {
            let (folder, account) = try await Self.book()
            defer { try? FileManager.default.removeItem(at: folder) }
            let token = try await Self.token(folder, level: "edit")
            var running: [Running] = []
            for _ in 0..<2 { running.append(try Self.process(folder, token: token)) }
            defer { for entry in running where entry.process.isRunning { entry.process.terminate() } }
            for (index, entry) in running.enumerated() {
                let line = Self.add("\(index + 1)", note: "Synthetic \(index)", account: account, id: 1)
                try entry.input.fileHandleForWriting.write(contentsOf: Data((line + "\n").utf8))
                try entry.input.fileHandleForWriting.close()
            }
            for entry in running {
                let written = entry.output.fileHandleForReading.readDataToEndOfFile()
                entry.process.waitUntilExit()
                let reply = try JSONDecoder().decode(NativeAgentJSON.self, from: written)
                #expect(reply["result"]?["structuredContent"]?["status"] == "committed")
            }
            let replies = try await Self.replies(folder, token: token, [Self.search(id: 1)])
            let notes = try #require(replies.first?["result"]?["structuredContent"]?["records"]?.items)
                .compactMap { $0["note"]?.text }
            #expect(Set(notes) == ["Synthetic 0", "Synthetic 1"])
        }

        private static func ledger(_ folder: URL) async throws -> LedgerBook {
            let (repository, identity) = try Book.open(folder)
            return try await repository.read(spaceID: identity.spaceID).ledger
        }

        private static func statement(_ count: Int, account: String) -> [NativeAgentJSON] {
            (0..<count).map { index in
                .object([
                    "source": "Bank 2025", "reference": .string("line-\(index)"),
                    "date": .string(String(format: "2025-%02d-%02d", index / 28 % 12 + 1, index % 28 + 1)),
                    "kind": "expense", "amount": .string("\(index + 1).00"), "currency": "EUR",
                    "account": .string(account),
                ])
            }
        }

        private static func exchange(
            _ running: Running, _ id: Int, _ name: String, _ arguments: [String: NativeAgentJSON],
            buffer: inout Data
        ) throws -> NativeAgentJSON {
            let body = try JSONEncoder().encode(NativeAgentJSON.object(arguments))
            let encoded = try #require(String(bytes: body, encoding: .utf8))
            let line =
                #"{"jsonrpc":"2.0","id":\#(id),"method":"tools/call","params":{"name":"\#(name)","#
                + #""arguments":\#(encoded),\#(meta)}}"# + "\n"
            try running.input.fileHandleForWriting.write(contentsOf: Data(line.utf8))
            while !buffer.contains(UInt8(ascii: "\n")) {
                let chunk = running.output.fileHandleForReading.availableData
                try #require(!chunk.isEmpty)
                buffer.append(chunk)
            }
            let end = try #require(buffer.firstIndex(of: UInt8(ascii: "\n")))
            let reply = try JSONDecoder().decode(NativeAgentJSON.self, from: buffer[buffer.startIndex..<end])
            buffer.removeSubrange(buffer.startIndex...end)
            #expect(reply["id"] == .integer(id))
            return try #require(reply["result"]?["structuredContent"])
        }

        @Test func anAgentProcessStagesAStatementOf600RowsInTwoCallsAndSubmitsIt() async throws {
            let (folder, account) = try await Self.book()
            defer { try? FileManager.default.removeItem(at: folder) }
            let token = try await Self.token(folder, level: "propose")
            let before = try await Self.ledger(folder)
            let running = try Self.process(folder, token: token)
            defer { if running.process.isRunning { running.process.terminate() } }
            let cash = account.id.rawValue.uuidString
            let rows = Self.statement(600, account: cash)
            var buffer = Data()
            let source: NativeAgentJSON = ["label": "Bank 2025", "kind": "statement", "account": .string(cash)]
            let first = try Self.exchange(
                running, 1, "history_stage",
                ["operationId": .string(UUID().uuidString), "sources": [source], "rows": .array(Array(rows[..<500]))],
                buffer: &buffer)
            let id = try #require(first["importId"]?.text)
            let rest: [String: NativeAgentJSON] = [
                "operationId": .string(UUID().uuidString), "importId": .string(id), "rows": .array(Array(rows[500...])),
            ]
            let second = try Self.exchange(running, 2, "history_stage", rest, buffer: &buffer)
            for reply in [first, second] {
                #expect(reply["rows"]?.items?.allSatisfy { $0["state"] == "staged" } == true)
            }
            #expect(first["rows"]?.items?.count == 500)
            #expect(second["rows"]?.items?.count == 100)
            #expect(second["importId"]?.text == id)
            #expect(second["total"] == 600)
            let check = try Self.exchange(running, 3, "history_check", ["importId": .string(id)], buffer: &buffer)
            #expect(check["balances"]?.items?.first?["source"] == "Bank 2025")
            #expect(check["notIncluded"]?.items?.isEmpty == true)
            let submitted = try Self.exchange(running, 4, "history_submit", ["importId": .string(id)], buffer: &buffer)
            #expect(submitted["state"] == "submitted")
            let listed = try Self.exchange(running, 5, "proposals", [:], buffer: &buffer)
            let imports = try #require(listed["imports"]?.items)
            #expect(imports.count == 1)
            #expect(imports.first?["id"]?.text == id)
            #expect(imports.first?["state"] == "submitted")
            #expect(imports.first?["rows"] == 600)
            try running.input.fileHandleForWriting.close()
            running.process.waitUntilExit()
            #expect(running.process.terminationStatus == 0)
            #expect(try await Self.ledger(folder) == before)
        }
    }
#endif
