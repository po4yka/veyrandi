import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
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
        var output: [Data] = []
        let stream = AsyncThrowingStream<String, any Error> { continuation in
            for line in lines { continuation.yield(line) }
            continuation.finish()
        }
        try await VeyrandiCLI.serve(book: folder, token: token, lines: stream) { output.append($0) }
        return try output.map { bytes in
            #expect(bytes.last == UInt8(ascii: "\n"))
            #expect(bytes.dropLast().contains(UInt8(ascii: "\n")) == false)
            return try JSONDecoder().decode(NativeAgentJSON.self, from: bytes)
        }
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
        #expect(own.first?["result"]?["tools"]?.items?.count == 6)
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

        private static func process(_ folder: URL, token: String) throws -> Running {
            let process = Process(), input = Pipe(), output = Pipe(), errors = Pipe()
            let products = Bundle(for: CLIAgentProductLocator.self).bundleURL.deletingLastPathComponent()
            process.executableURL = products.appending(path: "veyrandi")
            process.arguments = ["mcp", "--book", folder.path]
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
            let running = try Self.process(folder, token: token)
            let (process, input, output, errors) = (running.process, running.input, running.output, running.errors)
            defer { if process.isRunning { process.terminate() } }
            let lines = [
                Self.add("77.25", note: "Synthetic secret note", account: account, id: 1),
                Self.add("12,5O", note: "Synthetic bad row", account: account, id: 2), "not json", Self.search(id: 3),
            ]
            try input.fileHandleForWriting.write(contentsOf: Data((lines.joined(separator: "\n") + "\n").utf8))
            try input.fileHandleForWriting.close()
            let written = output.fileHandleForReading.readDataToEndOfFile()
            let diagnostics = try #require(
                String(bytes: errors.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8))
            process.waitUntilExit()
            #expect(process.terminationStatus == 0)
            let replies = try #require(String(bytes: written, encoding: .utf8)).split(separator: "\n")
            #expect(replies.count == 4)
            for reply in replies {
                let message = try JSONDecoder().decode(NativeAgentJSON.self, from: Data(reply.utf8))
                #expect(message["jsonrpc"] == "2.0")
            }
            for secret in [token, "77.25", "Synthetic secret note", "Synthetic cash", "12,5O"] {
                #expect(!diagnostics.contains(secret))
            }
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
    }
#endif
