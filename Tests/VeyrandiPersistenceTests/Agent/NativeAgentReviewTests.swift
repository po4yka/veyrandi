import Foundation
import Testing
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
        let states = try #require(Self.records(try await Self.review(fixture)).first)
        #expect(states.0?.active == true)
        #expect(states.1?.active == false)
        #expect(states.1?.note == "Market")
    }

    @Test func aRenamedCategoryShowsItsNameBeforeAndAfter() async throws {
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
        let call: NativeAgentJSON = [
            "operationId": .string(UUID().uuidString), "reason": "Rename", "operations": .array([operation]),
        ]
        let arguments = try #require(String(bytes: try call.encoded(), encoding: .utf8))
        let proposed = try #require(try await NativeAgentFixture.call(server, "apply", arguments).value)
        #expect(proposed["status"] == "proposed")
        let review = try await Self.review(fixture)
        #expect(!review.outdated)
        guard case .entity(let kind, let name, let fields) = try #require(review.changes.first).subject else {
            Issue.record("The change is not an entity change")
            return
        }
        #expect(kind == "categories")
        #expect(name == "Food")
        #expect(fields.contains { $0.path == "name" && $0.before == "Groceries" && $0.after == "Food" })
    }
}
