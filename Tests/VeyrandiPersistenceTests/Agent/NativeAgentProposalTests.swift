import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAgentProposalTests {
    private static func proposals(_ server: NativeAgentServer) async throws -> [NativeAgentJSON] {
        let listed = try #require(try await NativeAgentFixture.call(server, "proposals").value)
        return try #require(listed["proposals"]?.items)
    }

    @Test func aWriteUnderAProposeGrantWaitsForReviewAndChangesNoBook() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .propose)
        let operation = UUID()
        let call = NativeAgentFixture.add(NativeAgentFixture.row("12.50", account: unit), operation: operation)
        let first = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        #expect(first["status"] == "proposed")
        #expect(first["operation"] == .string(operation.uuidString))
        #expect(first["records"]?.items?.count == 1)
        #expect(try await fixture.records(server).isEmpty)
        let again = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        #expect(again["status"] == "proposed")
        let waiting = try await Self.proposals(server)
        #expect(waiting.count == 1)
        #expect(waiting.first?["state"] == "waiting")
        #expect(waiting.first?["tool"] == "add_records")
        #expect(waiting.first?["entities"] == 1)
        let other = NativeAgentFixture.add(NativeAgentFixture.row("99", account: unit), operation: operation)
        let conflict = try #require(try await NativeAgentFixture.call(server, "add_records", other).failure)
        #expect(conflict["code"] == "conflict")
        let schemas = try await NativeAgentFixture.schemas(server)
        #expect(NativeAgentFixture.conforms(first, to: try #require(schemas["add_records"])))
        let listed = try #require(try await NativeAgentFixture.call(server, "proposals").value)
        #expect(NativeAgentFixture.conforms(listed, to: try #require(schemas["proposals"])))
    }

    @Test func anEditGrantCommitsTwentyEntitiesAndProposesTwentyOne() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .edit)
        func rows(_ count: Int, from start: Int) -> String {
            (0..<count).map { NativeAgentFixture.row("\(start + $0)", day: 1 + $0 % 28, account: unit) }
                .joined(separator: ",")
        }
        let twenty = try #require(
            try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(rows(20, from: 1))).value)
        #expect(twenty["status"] == "committed")
        #expect(try await fixture.records(server).count == 20)
        let more = try #require(
            try await NativeAgentFixture.call(
                server, "add_records", NativeAgentFixture.add(rows(21, from: 100))
            ).value)
        #expect(more["status"] == "proposed")
        #expect(try await fixture.records(server).count == 20)
        #expect(try await Self.proposals(server).first?["entities"] == 21)
    }

    @Test func anApprovedProposalIsInTheBookWithItsGrantAndTheAgentReadsItsState() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .propose)
        let rows = (1...3).map { NativeAgentFixture.row("\($0)", day: $0, account: unit) }.joined(separator: ",")
        let call = NativeAgentFixture.add(rows, reason: "Import of three")
        _ = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        let proposal = try #require(fixture.proposals.all(at: NativeAgentFixture.instant).first)
        let preview = try NativeAgentProposalReview.preview(
            proposal, in: try await fixture.repository.read(spaceID: fixture.space).ledger,
            at: NativeAgentFixture.instant)
        #expect(preview.book.events.count == 3)
        _ = try await NativeAgentProposalReview.approve(
            proposal, store: fixture.proposals, repository: fixture.repository, at: NativeAgentFixture.instant)
        #expect(try await fixture.records(server).count == 3)
        let journal = try await fixture.repository.read(spaceID: fixture.space).ledger.journal
        #expect(journal.last?.command.reason == "Agent Laptop agent: Import of three")
        #expect(try await Self.proposals(server).first?["state"] == "approved")
        let again = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        #expect(again["status"] == "replayed")
        #expect(try await fixture.records(server).count == 3)
        await #expect(throws: DomainValidationError.conflict) {
            try await NativeAgentProposalReview.approve(
                proposal, store: fixture.proposals, repository: fixture.repository, at: NativeAgentFixture.instant)
        }
    }

    @Test func aRejectedProposalLeavesTheBookAndTheAgentReadsItsState() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .propose)
        let call = NativeAgentFixture.add(NativeAgentFixture.row("12.50", account: unit))
        _ = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        let proposal = try #require(fixture.proposals.all(at: NativeAgentFixture.instant).first)
        try fixture.proposals.resolve(proposal.id, as: .rejected, at: NativeAgentFixture.instant)
        #expect(try await fixture.records(server).isEmpty)
        #expect(try await Self.proposals(server).first?["state"] == "rejected")
        let again = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        #expect(again["status"] == "rejected")
        #expect(try await fixture.records(server).isEmpty)
    }

    @Test func aProposalIsOutdatedWhenItsRecordChangedAndStaysValidAfterAnUnrelatedChange() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        try await fixture.expense("10", day: 1, unit: unit)
        try await fixture.expense("20", day: 2, unit: unit)
        let editor = fixture.writer(level: .edit)
        let proposer = fixture.writer(level: .propose)
        let read = try await fixture.records(editor)
        let set = #""set":{"category":"\#(category.id.rawValue.uuidString)"}"#
        func update(_ record: NativeAgentJSON) -> String {
            #"{"operationId":"\#(UUID().uuidString)","reason":"Recategorize","#
                + #""records":[\#(NativeAgentFixture.refs([record]))],\#(set)}"#
        }
        let first = try #require(read.first)
        let second = try #require(read.last)
        _ = try #require(try await NativeAgentFixture.call(proposer, "update_records", update(first)).value)
        let proposal = try #require(fixture.proposals.all(at: NativeAgentFixture.instant).first)
        try await fixture.expense("5", day: 3, unit: unit)
        _ = try #require(try await NativeAgentFixture.call(editor, "update_records", update(second)).value)
        let unrelated = try await fixture.repository.read(spaceID: fixture.space).ledger
        _ = try NativeAgentProposalReview.preview(proposal, in: unrelated, at: NativeAgentFixture.instant)
        _ = try #require(try await NativeAgentFixture.call(editor, "update_records", update(first)).value)
        let changed = try await fixture.repository.read(spaceID: fixture.space).ledger
        #expect(throws: DomainValidationError.conflict) {
            try NativeAgentProposalReview.preview(proposal, in: changed, at: NativeAgentFixture.instant)
        }
        await #expect(throws: DomainValidationError.conflict) {
            try await NativeAgentProposalReview.approve(
                proposal, store: fixture.proposals, repository: fixture.repository, at: NativeAgentFixture.instant)
        }
        #expect(fixture.proposals.find(proposal.id)?.state == .waiting)
    }

    @Test func aGrantHoldsAtMostFiftyWaitingProposals() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .propose)
        for index in 0..<50 {
            let call = NativeAgentFixture.add(
                NativeAgentFixture.row("\(index + 1)", day: 1 + index % 28, account: unit))
            _ = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        }
        let next = NativeAgentFixture.add(NativeAgentFixture.row("999", account: unit))
        let failure = try #require(try await NativeAgentFixture.call(server, "add_records", next).failure)
        #expect(failure["code"] == "rate")
        #expect(failure["message"]?.text?.contains("50 proposals") == true)
        #expect(fixture.proposals.all(at: NativeAgentFixture.instant).count == 50)
    }

    @Test func resolvedProposalsLeaveAfterSevenDaysAndARevokedGrantRejectsItsWaitingOnes() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .propose)
        for amount in ["1", "2"] {
            let call = NativeAgentFixture.add(NativeAgentFixture.row(amount, account: unit))
            _ = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        }
        let store = fixture.proposals
        let now = NativeAgentFixture.instant
        try store.reject(grant: NativeAgentFixture.grant, at: now)
        #expect(store.all(at: now).allSatisfy { $0.state == .rejected })
        #expect(store.all(at: now.addingTimeInterval(6 * 86_400)).count == 2)
        let later = now.addingTimeInterval(7 * 86_400)
        #expect(store.all(at: later).isEmpty)
        try store.prune(at: later)
        #expect(store.all(at: now).isEmpty)
        #expect(throws: DomainValidationError.conflict) {
            try store.resolve(UUID(), as: .approved, at: now)
        }
    }
}
