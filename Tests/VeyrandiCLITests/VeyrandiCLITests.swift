import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiCLI

struct VeyrandiCLITests {
    @Test func commitOpensTheBookAndReadReopensTheSameStore() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let empty = try await VeyrandiCLI.run(["read", "--book", folder.path], input: { Data() })
        let identity = try Data(contentsOf: folder.appending(path: "identity.json"))
        let book = try JSONDecoder().decode(Book.self, from: identity)
        #expect(try object(empty.text, "ledger", "accounts").isEmpty)

        let metadata = try RecordMetadata(
            spaceID: book.spaceID, createdAt: Date(timeIntervalSince1970: 1_790_208_000))
        let account = try Account(metadata: metadata, name: "Source", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: metadata.spaceID, id: account.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("500", currency: .eur),
            date: FinancialDate(year: 2026, month: 9, day: 24))
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "setup"),
            operations: [.account(account), .unit(unit), .opening(opening)], authorDeviceID: UUID())
        let input = try NativeLedgerJSON.encode(command)

        let committed = try await VeyrandiCLI.run(["commit", "--book", folder.path], input: { input })
        #expect(committed.note == nil)
        let openings = try object(committed.text, "ledger", "openings")
        #expect(try #require(openings.first)["amount"] as? [String: String] == ["amount": "500", "currency": "EUR"])

        let replayed = try await VeyrandiCLI.run(["commit", "--book", folder.path], input: { input })
        #expect(replayed.note == "replayed \(command.identity.operationID)")

        let reopened = try await VeyrandiCLI.run(["read", "--book", folder.path], input: { Data() })
        #expect(try object(reopened.text, "ledger", "accounts").first?["name"] as? String == "Source")
        #expect(try object(reopened.text, "ledger", "openings").count == 1)
    }

    @Test func invalidInputAndUnknownVerbsFail() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        await #expect(throws: (any Error).self) {
            try await VeyrandiCLI.run(["commit", "--book", folder.path], input: { Data("{}".utf8) })
        }
        await #expect(throws: VeyrandiCLI.Failure.self) { try await VeyrandiCLI.run([], input: { Data() }) }
        await #expect(throws: VeyrandiCLI.Failure.self) {
            try await VeyrandiCLI.run(["read", "--book"], input: { Data() })
        }
    }

    @Test func aMisspelledOptionFailsAndOpensNoBook() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        for verb in ["read", "commit"] {
            await #expect(throws: VeyrandiCLI.Failure.self) {
                try await VeyrandiCLI.run([verb, "--boook", folder.path], input: { Data() })
            }
        }
        #expect(!FileManager.default.fileExists(atPath: folder.path))
    }

    @Test func captureParsesTextWithoutAStore() async throws {
        let output = try await VeyrandiCLI.run(["capture", "coffee", "4.50"], input: { Data() })
        let items = try object(output.text, "items")
        let first = try #require(items.first)
        // Amounts print in the canonical exact form, so 4.50 is 4.5.
        #expect(first["amount"] as? String == "4.5")
        #expect(first["name"] as? String == "coffee")
        #expect(first["kind"] as? String == "expense")
    }

    private func object(_ text: String, _ path: String...) throws -> [[String: Any]] {
        var value: Any = try JSONSerialization.jsonObject(with: Data(text.utf8))
        for key in path { value = try #require((value as? [String: Any])?[key]) }
        return try #require(value as? [[String: Any]])
    }
}
