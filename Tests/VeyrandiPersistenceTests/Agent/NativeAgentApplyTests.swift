import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiMCP
import VeyrandiPersistence

struct NativeAgentApplyTests {
    private static func call(_ operations: [NativeAgentJSON]) throws -> String {
        let body: NativeAgentJSON = [
            "operationId": .string(UUID().uuidString), "reason": "Tidy the book", "operations": .array(operations),
        ]
        return try #require(String(bytes: try body.encoded(), encoding: .utf8))
    }

    private static func changed(
        _ value: NativeAgentJSON, _ changes: [String: NativeAgentJSON], removing: [String] = []
    ) -> NativeAgentJSON {
        guard case .object(var fields) = value else { return value }
        for (key, change) in changes { fields[key] = change }
        for key in removing { fields[key] = nil }
        return .object(fields)
    }

    private static func categories(_ server: NativeAgentServer) async throws -> [NativeAgentJSON] {
        let listed = try #require(
            try await NativeAgentFixture.call(server, "list", #"{"kind":"categories"}"#).value)
        return try #require(listed["items"]?.items)
    }

    @Test func applySavesANewEntityAndChangesAnExistingOneWithItsRevision() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let server = fixture.writer()
        let groceries = try #require(try await Self.categories(server).first)
        let fuel = Self.changed(groceries, ["name": "Fuel"], removing: ["id", "metadata"])
        let food = Self.changed(groceries, ["name": "Food"])
        let revision = try #require(groceries["metadata"]?["revision"])
        let applied = try #require(
            try await NativeAgentFixture.call(
                server, "apply",
                try Self.call([
                    ["kind": "category", "value": fuel], ["kind": "category", "value": food, "revision": revision],
                    ["kind": "tag", "value": ["name": "Trip"]],
                ])
            ).value)
        #expect(applied["status"] == "committed")
        let after = try await Self.categories(server)
        #expect(Set(after.compactMap { $0["name"]?.text }) == ["Fuel", "Food"])
        let tags = try #require(try await NativeAgentFixture.call(server, "list", #"{"kind":"tags"}"#).value)
        #expect(tags["items"]?.items?.compactMap { $0["name"]?.text } == ["Trip"])
        let renamed = try #require(after.first { $0["name"] == "Food" })
        #expect(renamed["id"] == groceries["id"])
        #expect(renamed["metadata"]?["revision"] != revision)
        let stale = try #require(
            try await NativeAgentFixture.call(
                server, "apply",
                try Self.call([
                    ["kind": "category", "value": Self.changed(food, ["name": "Meals"]), "revision": revision]
                ])
            ).failure)
        #expect(stale["code"] == "conflict")
        #expect(stale["items"]?.items?.first?["operation"] == 0)
        #expect(stale["items"]?.items?.first?["revision"] == renamed["metadata"]?["revision"])
        let missing = try #require(
            try await NativeAgentFixture.call(
                server, "apply", try Self.call([["kind": "category", "value": Self.changed(food, ["name": "Meals"])]])
            ).failure)
        #expect(missing["code"] == "invalid")
        #expect(try await Self.categories(server) == after)
        let journal = try await fixture.repository.read(spaceID: fixture.space).ledger.journal
        #expect(journal.last?.command.reason == "Agent Laptop agent: Tidy the book")
    }

    @Test func applyChangesTheNoteOfARecord() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        try await fixture.expense("12.50", day: 20, note: "Markt", unit: unit)
        let server = fixture.writer()
        let id = try #require(try await fixture.records(server).first?["id"]?.text)
        let event = try #require(
            try await NativeAgentFixture.call(server, "get", #"{"kind":"events","id":"\#(id)"}"#).value?["item"])
        let content = Self.changed(try #require(event["content"]), ["note": "Market"])
        let revision = try #require(event["metadata"]?["revision"])
        let applied = try #require(
            try await NativeAgentFixture.call(
                server, "apply",
                try Self.call([
                    ["kind": "event", "value": Self.changed(event, ["content": content]), "revision": revision]
                ])
            ).value)
        #expect(applied["status"] == "committed")
        #expect(applied["records"]?.items?.first?["note"] == "Market")
        let record = try #require(try await fixture.records(server).first)
        #expect(record["note"] == "Market")
        #expect(record["movements"]?.items?.first?["amount"] == "-12.5")
    }

    @Test func oneInvalidOperationStopsEveryOperationOfTheCall() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let server = fixture.writer()
        let before = try await Self.categories(server)
        let groceries = try #require(before.first)
        func new(_ name: NativeAgentJSON) -> NativeAgentJSON {
            ["kind": "category", "value": Self.changed(groceries, ["name": name], removing: ["id", "metadata"])]
        }
        for bad in [new(""), new(7), ["kind": "category", "value": "text"]] {
            let failure = try #require(
                try await NativeAgentFixture.call(server, "apply", try Self.call([new("First"), new("Second"), bad]))
                    .failure)
            #expect(failure["code"] == "invalid")
            #expect(failure["items"]?.items?.first?["operation"] == 2)
        }
        #expect(try await Self.categories(server) == before)
    }

    @Test func applyRefusesAnEntityOfAnotherBook() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let server = fixture.writer()
        let before = try await Self.categories(server)
        let groceries = try #require(before.first)
        let metadata = Self.changed(
            try #require(groceries["metadata"]), ["space": .string(UUID().uuidString), "revision": 0])
        let foreign = Self.changed(groceries, ["id": .string(UUID().uuidString), "metadata": metadata])
        let failure = try #require(
            try await NativeAgentFixture.call(
                server, "apply", try Self.call([["kind": "category", "value": foreign]])
            ).failure)
        #expect(failure["code"] == "invalid")
        #expect(try String(bytes: failure.encoded(), encoding: .utf8)?.contains("scopeMismatch") == true)
        #expect(try await Self.categories(server) == before)
    }

    @Test func eachOperationKindIsEitherForApplyOrRefusedByName() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let server = fixture.writer()
        let allowed = [
            "account", "unit", "opening", "event", "reconciliation", "category", "tag", "place", "rule", "template",
            "reorderCategories", "reorderAccounts", "counterparty", "budget", "repeatingPayment", "fundingTarget",
            "goal", "debt", "investmentAsset", "investmentHolding", "noncashPosition", "capitalSnapshot",
        ]
        let refused = [
            "reviewedSubscription", "reviewedInvestmentOpening", "reviewedInvestmentTrade",
            "reviewedInvestmentReversal", "reviewedInvestmentAction", "reviewedInvestmentActionReversal",
            "reviewedDebtSettlement", "reviewedDebtSettlementChange", "receivedCashAssignment",
            "reviewedFundingUse", "reviewedPlanFundingUse", "reviewedFundingProposal", "reviewedFundingMove",
            "reviewedGoalRelease", "trashEvents", "restore",
        ]
        #expect(allowed.count == 22)
        #expect(refused.count == 16)
        let before = try await fixture.repository.read(spaceID: fixture.space).ledger
        for kind in allowed {
            let failure = try #require(
                try await NativeAgentFixture.call(
                    server, "apply", try Self.call([["kind": .string(kind), "value": ["unknown": true]]])
                ).failure)
            #expect(failure["code"] == "invalid", "\(kind)")
        }
        for kind in refused {
            let failure = try #require(
                try await NativeAgentFixture.call(
                    server, "apply", try Self.call([["kind": .string(kind), "value": [:]]])
                ).failure)
            #expect(failure["code"] == "unsupported", "\(kind)")
            #expect(failure["items"]?.items?.first?["field"] == .string(kind))
        }
        #expect(try await fixture.repository.read(spaceID: fixture.space).ledger == before)
        #expect(try await fixture.proposals.all(at: NativeAgentFixture.instant).isEmpty)
        let unknown = try #require(
            try await NativeAgentFixture.call(
                server, "apply", try Self.call([["kind": "grant", "value": [:]]])
            ).failure)
        #expect(unknown["code"] == "invalid")
    }

    @Test func applyUnderAProposeGrantWaitsForReview() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let server = fixture.writer(level: .propose)
        let before = try await Self.categories(server)
        let fuel = Self.changed(try #require(before.first), ["name": "Fuel"], removing: ["id", "metadata"])
        let proposed = try #require(
            try await NativeAgentFixture.call(
                server, "apply", try Self.call([["kind": "category", "value": fuel]])
            ).value)
        #expect(proposed["status"] == "proposed")
        #expect(try await Self.categories(server) == before)
        let proposal = try #require(try await fixture.proposals.all(at: NativeAgentFixture.instant).first)
        #expect(proposal.entities == 1)
        _ = try await NativeAgentProposalReview.approve(
            proposal, store: fixture.proposals, repository: fixture.repository, at: NativeAgentFixture.instant)
        #expect(try await Self.categories(server).contains { $0["name"] == "Fuel" })
    }
}
