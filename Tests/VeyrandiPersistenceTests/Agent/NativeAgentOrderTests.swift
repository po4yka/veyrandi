import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiMCP
import VeyrandiPersistence

struct NativeAgentOrderTests {
    @Test(arguments: ["categories", "accounts"])
    func reorderRequiresCurrentRevisionsForEveryMember(kind: String) async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let server = fixture.writer()
        if kind == "accounts" {
            _ = try await fixture.addAccount("Second", currency: .eur)
        } else {
            let category = try #require(try await list(kind, server).first)
            guard case .object(var fields) = category else { throw CocoaError(.coderInvalidValue) }
            fields["id"] = nil
            fields["metadata"] = nil
            fields["name"] = "Second"
            _ = try #require(try await apply("category", .object(fields), server).value)
        }
        let first = try await list(kind, server)
        let refs = try first.map { item -> NativeAgentJSON in
            ["id": try #require(item["id"]), "revision": try #require(item["metadata"]?["revision"])]
        }
        let operation = kind == "accounts" ? "reorderAccounts" : "reorderCategories"
        let missing = try await apply(operation, .array(first.compactMap { $0["id"] }), server)
        #expect(missing.failure?["code"] == "invalid")
        let proposed = try await apply(operation, .array(refs.reversed()), fixture.writer(level: .propose))
        #expect(proposed.value?["status"] == "proposed")
        let proposal = try #require(try await fixture.proposals.all(at: NativeAgentFixture.instant).first)
        let book = try await fixture.repository.read(spaceID: fixture.space).ledger
        let review = NativeAgentProposalReview.review(proposal, in: book, at: NativeAgentFixture.instant)
        #expect(review.changes.count == first.count)
        for (index, item) in first.enumerated() {
            let name = try #require(item["name"]?.text)
            let position = review.changes.compactMap { change -> NativeAgentReviewField? in
                guard case .entity(_, name, let fields) = change.subject else { return nil }
                return fields.first { $0.path == "position" }
            }.first
            #expect(position?.before == String(index + 1))
            #expect(position?.after == String(first.count - index))
        }
        let changed = try await apply(operation, .array(refs.reversed()), server)
        #expect(changed.value?["status"] == "committed")
        let stale = try await apply(operation, .array(refs), server)
        #expect(stale.failure?["code"] == "conflict")
        let after = try await list(kind, server)
        #expect(after.compactMap { $0["id"] } == Array(first.compactMap { $0["id"] }.reversed()))
    }

    private func list(_ kind: String, _ server: NativeAgentServer) async throws -> [NativeAgentJSON] {
        try #require(try await NativeAgentFixture.call(server, "list", #"{"kind":"\#(kind)"}"#).value?["items"]?.items)
    }

    private func apply(_ kind: String, _ value: NativeAgentJSON, _ server: NativeAgentServer) async throws
        -> (value: NativeAgentJSON?, failure: NativeAgentJSON?)
    {
        let input: NativeAgentJSON = [
            "operationId": .string(UUID().uuidString), "reason": "Order",
            "operations": [["kind": .string(kind), "value": value]],
        ]
        return try await NativeAgentFixture.call(
            server, "apply", try #require(String(bytes: input.encoded(), encoding: .utf8)))
    }
}
