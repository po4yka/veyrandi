import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAgentReviewTests {
    private static func review(_ fixture: NativeAgentFixture) async throws -> NativeAgentReview {
        let proposal = try #require(try await fixture.proposals.all(at: NativeAgentFixture.instant).first)
        let book = try await fixture.repository.read(spaceID: fixture.space).ledger
        return NativeAgentProposalReview.review(proposal, in: book, at: NativeAgentFixture.instant)
    }

    private static func records(_ review: NativeAgentReview) -> [(NativeAgentReviewRecord?, NativeAgentReviewRecord?)] {
        review.changes.compactMap { change in
            if case .record(let before, let after, _) = change.subject { (before, after) } else { nil }
        }
    }

    @Test func aProposalOfNewRecordsShowsEachRecordWithItsAccountAndExactAmount() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .propose)
        let rows = (1...3).map {
            NativeAgentFixture.row("\($0).50", day: $0, account: unit, extra: #","note":"Lunch \#($0)""#)
        }.joined(separator: ",")
        _ = try #require(try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(rows)).value)
        let review = try await Self.review(fixture)
        #expect(!review.outdated)
        let records = Self.records(review)
        #expect(records.count == 3)
        #expect(records.allSatisfy { $0.0 == nil })
        let added = records.compactMap(\.1).sorted { $0.date < $1.date }
        #expect(added.map(\.note) == ["Lunch 1", "Lunch 2", "Lunch 3"])
        let day = try FinancialDate(year: 2026, month: 11, day: 1)
        let spent = try Money("-1.50", currency: .eur)
        #expect(added.first?.date == day)
        #expect(added.first?.amounts.map(\.account) == ["Cash"])
        #expect(added.first?.amounts.map(\.money) == [spent])
        #expect(added.allSatisfy { $0.active })
        for change in review.changes {
            guard case .record(nil, let record?, let fields) = change.subject else {
                Issue.record("Expected a new record")
                continue
            }
            #expect(fields.contains { $0.path == "content.components.1.purpose" && $0.after == "expense" })
            let amount = try #require(record.amounts.first).money.amount.canonicalString
            #expect(fields.contains { $0.path == "content.movements.1.amount.amount" && $0.after == amount })
            #expect(fields.allSatisfy { $0.before == nil })
        }
    }

    @Test func aProposalCreatedBetweenWholeSecondsCanBeReviewedAndApproved() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let instant = NativeAgentFixture.instant.addingTimeInterval(0.25)
        let book = fixture.book(at: instant)
        let server = fixture.server(level: .propose, tools: NativeAgentWriteTools.tools(book))
        let row = NativeAgentFixture.row("1.25", day: 1, account: unit)
        _ = try #require(try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(row)).value)
        let proposal = try #require(try await fixture.proposals.all(at: instant).first)
        let read = try await fixture.repository.read(spaceID: fixture.space)
        let review = NativeAgentProposalReview.review(proposal, in: read.ledger, at: instant)
        #expect(!review.outdated)
        let record = try #require(Self.records(review).first?.1)
        #expect(record.amounts.first?.money == (try Money("-1.25", currency: .eur)))
        let accepted = try await NativeAgentProposalReview.approve(
            proposal, store: fixture.proposals, repository: fixture.repository, at: instant)
        #expect(accepted.read.ledger.events.count == 1)
    }

    @Test func agentNumbersPreserveExactIntegersAndFractionalValues() throws {
        let input = Data("[9007199254740993,9223372036854775807,-0.25]".utf8)
        let decoded = try JSONDecoder().decode(NativeAgentJSON.self, from: input)
        #expect(decoded == [.integer(9_007_199_254_740_993), .integer(Int.max), .number(-0.25)])
        for number in ["9223372036854775808", "1e999"] {
            #expect(throws: DecodingError.self) {
                try JSONDecoder().decode(NativeAgentJSON.self, from: Data(number.utf8))
            }
        }
    }

    @Test func aCategoryChangeShowsBothStatesAndGoesOutdatedOnlyWhenItsRecordChanges() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        try await fixture.expense("10", day: 1, note: "Market", unit: unit)
        let editor = fixture.writer(level: .edit)
        let record = try #require(try await fixture.records(editor).first)
        func update(_ set: String) -> String {
            #"{"operationId":"\#(UUID().uuidString)","reason":"Recategorize","#
                + #""records":[\#(NativeAgentFixture.refs([record]))],"set":\#(set)}"#
        }
        let set = #"{"category":"\#(category.id.rawValue.uuidString)"}"#
        let proposer = fixture.writer(level: .propose)
        _ = try #require(try await NativeAgentFixture.call(proposer, "update_records", update(set)).value)
        let first = try await Self.review(fixture)
        let states = try #require(Self.records(first).first)
        #expect(states.0?.note == "Market")
        #expect(states.0?.categories == [])
        #expect(states.1?.categories == ["Groceries"])
        guard case .record(_, _, let fields) = try #require(first.changes.first).subject else {
            Issue.record("The change is not a record change")
            return
        }
        let identifier = category.id.rawValue.uuidString.lowercased()
        #expect(fields.contains { $0.before == nil && $0.after?.lowercased() == identifier })
        try await fixture.expense("5", day: 3, unit: unit)
        let unrelated = try await Self.review(fixture)
        #expect(!unrelated.outdated)
        _ = try #require(try await NativeAgentFixture.call(editor, "update_records", update(set)).value)
        let later = try await Self.review(fixture)
        #expect(later.outdated)
        #expect(later.changes.isEmpty)
    }

    @Test func aRemovalShowsTheRecordAsNoLongerActive() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        try await fixture.expense("10", day: 1, note: "Market", unit: unit)
        let server = fixture.writer(level: .propose)
        let refs = NativeAgentFixture.refs(try await fixture.records(server))
        let call = #"{"operationId":"\#(UUID().uuidString)","reason":"Clean up","records":[\#(refs)]}"#
        _ = try #require(try await NativeAgentFixture.call(server, "trash_records", call).value)
        let review = try await Self.review(fixture)
        let change = try #require(review.changes.first)
        guard case .record(_, _, let fields) = change.subject else {
            Issue.record("Expected a removed record")
            return
        }
        #expect(fields.contains { $0.path.hasPrefix("state") && $0.after != nil })
        let states = try #require(Self.records(review).first)
        #expect(states.0?.active == true)
        #expect(states.1?.active == false)
        #expect(states.1?.note == "Market")
    }

    @Test func aCategoryAndTagWithTheSameIdentifierShowSeparateChanges() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let server = fixture.writer(level: .propose)
        let listed = try #require(try await NativeAgentFixture.call(server, "list", #"{"kind":"categories"}"#).value)
        var groceries = try #require(listed["items"]?.items?.first)
        let revision = try #require(groceries["metadata"]?["revision"])
        if case .object(var fields) = groceries {
            fields["name"] = "Food"
            groceries = .object(fields)
        }
        let operation: NativeAgentJSON = ["kind": "category", "value": groceries, "revision": revision]
        let tag: NativeAgentJSON = ["kind": "tag", "value": ["id": try #require(groceries["id"]), "name": "Weekly"]]
        let call: NativeAgentJSON = [
            "operationId": .string(UUID().uuidString), "reason": "Rename", "operations": .array([operation, tag]),
        ]
        let arguments = try #require(String(bytes: try call.encoded(), encoding: .utf8))
        let proposed = try #require(try await NativeAgentFixture.call(server, "apply", arguments).value)
        #expect(proposed["status"] == "proposed")
        let review = try await Self.review(fixture)
        #expect(!review.outdated)
        #expect(Set(review.changes.map(\.id)).count == 2)
        #expect(
            review.changes.contains {
                guard case .entity("tags", "Weekly", let fields) = $0.subject else { return false }
                return fields.contains { $0.path == "name" && $0.before == nil && $0.after == "Weekly" }
            })
        guard case .entity(let kind, let name, let fields) = try #require(review.changes.first).subject else {
            Issue.record("The change is not an entity change")
            return
        }
        #expect(kind == "categories")
        #expect(name == "Food")
        #expect(fields.contains { $0.path == "name" && $0.before == "Groceries" && $0.after == "Food" })
    }
}
