import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiMCP
import VeyrandiPersistence

struct NativeAgentProposalTests {
    private static func proposals(_ server: NativeAgentServer) async throws -> [NativeAgentJSON] {
        let listed = try #require(try await NativeAgentFixture.call(server, "proposals").value)
        return try #require(listed["proposals"]?.items)
    }

    @Test func approvalRechecksEachRowsDuplicatePermission() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .propose)
        let instant = NativeAgentFixture.instant
        func propose(_ rows: String) async throws -> NativeAgentProposal {
            let id = UUID()
            let call = NativeAgentFixture.add(rows, operation: id)
            _ = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
            return try #require(try await fixture.proposals.find(id, at: instant))
        }
        func approve(_ proposal: NativeAgentProposal) async throws {
            _ = try await NativeAgentProposalReview.approve(
                proposal, store: fixture.proposals, repository: fixture.repository, at: instant)
        }
        let one = NativeAgentFixture.row("1", account: unit)
        let two = NativeAgentFixture.row("2", account: unit)
        let allowed = NativeAgentFixture.row("1", account: unit, extra: #","allowDuplicate":true"#)
        let first = try await propose(one + "," + two)
        let second = try await propose(allowed + "," + two)
        let intended = try await propose(allowed)
        try await approve(first)
        let book = try await fixture.ledger()
        let preview = #expect(throws: NativeAgentToolError.self) {
            try NativeAgentProposalReview.preview(second, in: book, at: instant)
        }
        #expect(preview?.code == .duplicate)
        let failure = await #expect(throws: NativeAgentToolError.self) { try await approve(second) }
        #expect(failure?.code == .duplicate)
        #expect(try await fixture.records(server).count == 2)
        try await approve(intended)
        #expect(try await fixture.records(server).count == 3)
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

    @Test func anEditGrantCommitsOneHundredEntitiesInOneHourAndProposesTheNext() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .edit)
        func add(_ count: Int, from start: Int, on server: NativeAgentServer) async throws -> NativeAgentJSON {
            let rows = (0..<count).map { NativeAgentFixture.row("\(start + $0)", day: 1 + $0 % 28, account: unit) }
            return try #require(
                try await NativeAgentFixture.call(
                    server, "add_records", NativeAgentFixture.add(rows.joined(separator: ","))
                ).value)
        }
        for batch in 0..<5 {
            #expect(try await add(20, from: 1 + batch * 100, on: server)["status"] == "committed")
        }
        #expect(try await add(1, from: 900, on: server)["status"] == "proposed")
        #expect(try await fixture.records(server).count == 100)
        let book = fixture.book(at: NativeAgentFixture.instant.addingTimeInterval(3_600))
        let later = fixture.server(tools: NativeAgentReadTools.tools(book) + NativeAgentWriteTools.tools(book))
        #expect(try await add(1, from: 950, on: later)["status"] == "committed")
    }

    @Test func aChangedCopiedOrUnsignedGrantOrProposalFileIsRefused() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .propose)
        let operation = UUID()
        let call = NativeAgentFixture.add(NativeAgentFixture.row("5", account: unit), operation: operation)
        #expect(try await NativeAgentFixture.call(server, "add_records", call).value?["status"] == "proposed")
        let queue = fixture.folder.appending(path: "Proposals")
        let file = queue.appending(path: "\(operation).json")
        let sealed = try Data(contentsOf: file)
        let text = try #require(String(bytes: sealed.dropFirst(32), encoding: .utf8))
        let changed = text.replacingOccurrences(of: "\"entities\":1", with: "\"entities\":0")
        #expect(changed != text)
        try (sealed.prefix(32) + Data(changed.utf8)).write(to: file)
        #expect(try await NativeAgentFixture.call(server, "proposals").failure?["code"] == "unavailable")
        try sealed.write(to: file)
        #expect(try await Self.proposals(server).count == 1)
        let copy = queue.appending(path: "\(UUID()).json")
        try sealed.write(to: copy)
        #expect(try await NativeAgentFixture.call(server, "proposals").failure?["code"] == "unavailable")
        try FileManager.default.removeItem(at: copy)
        #expect(try await Self.proposals(server).count == 1)

        let waiting = try #require(try await fixture.proposals.find(operation, at: NativeAgentFixture.instant))
        let grants = fixture.folder.appending(path: "api-grants.json")
        let signed = try Data(contentsOf: grants)
        #expect(fixture.grants.grants().count == 1)
        try Data(signed.dropFirst(32)).write(to: grants)
        #expect(fixture.grants.grants().isEmpty)
        #expect(throws: NativeAutomationSealError.invalid) { try fixture.grants.grant(id: fixture.grant) }
        let renamed = try #require(String(bytes: signed.dropFirst(32), encoding: .utf8))
            .replacingOccurrences(of: "readAndEdit", with: "readAndAdd")
        try (signed.prefix(32) + Data(renamed.utf8)).write(to: grants)
        #expect(throws: NativeAutomationSealError.invalid) { try fixture.grants.grant(id: fixture.grant) }
        let unreadable = try Data(contentsOf: grants)
        #expect(throws: NativeAutomationSealError.invalid) {
            try fixture.grants.issue(
                name: "Next agent", scope: .read, lifetime: .days(1), book: fixture.space.rawValue,
                at: NativeAgentFixture.instant)
        }
        #expect(try Data(contentsOf: grants) == unreadable)
        await #expect(throws: NativeAgentToolError.self) {
            try await fixture.proposals.all(at: NativeAgentFixture.instant)
        }
        #expect(try Data(contentsOf: file) == sealed)
        let next = try fixture.grants.replaceUnreadable(
            name: "Next agent", scope: .read, lifetime: .days(1), book: fixture.space.rawValue,
            at: NativeAgentFixture.instant)
        #expect(fixture.grants.grants().map(\.id) == [next.grant.id])
        let reviewed = try await fixture.proposals.all(at: NativeAgentFixture.instant)
        #expect(reviewed.map(\.state) == [.rejected])
        #expect(reviewed.first?.resolvedAt == NativeAgentFixture.instant)
        await #expect(throws: DomainValidationError.conflict) {
            try await NativeAgentProposalReview.approve(
                waiting, store: fixture.proposals, repository: fixture.repository, at: NativeAgentFixture.instant)
        }
        #expect(try await fixture.repository.read(spaceID: fixture.space).ledger.events.isEmpty)
        let expiry = NativeAgentFixture.instant.addingTimeInterval(NativeAgentProposalStore.retention)
        #expect(try await fixture.proposals.all(at: expiry).isEmpty)
    }

    @Test func anApprovedProposalIsInTheBookWithItsGrantAndTheAgentReadsItsState() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .propose)
        let rows = (1...3).map { NativeAgentFixture.row("\($0)", day: $0, account: unit) }.joined(separator: ",")
        let call = NativeAgentFixture.add(rows, reason: "Import of three")
        _ = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        let proposal = try #require(try await fixture.proposals.all(at: NativeAgentFixture.instant).first)
        let preview = try NativeAgentProposalReview.preview(
            proposal, in: try await fixture.repository.read(spaceID: fixture.space).ledger,
            at: NativeAgentFixture.instant)
        #expect(preview.book.events.count == 3)
        _ = try await NativeAgentProposalReview.approve(
            proposal, store: fixture.proposals, repository: fixture.repository, at: NativeAgentFixture.instant)
        #expect(try await fixture.records(server).count == 3)
        let journal = try await fixture.repository.read(spaceID: fixture.space).ledger.journal
        #expect(journal.last?.command.reason == "Agent Laptop agent: Import of three")
        let approved = try await fixture.repository.read(spaceID: fixture.space).ledger.events
        #expect(approved.map { $0.origin?.agent } == Array(repeating: "Laptop agent", count: 3))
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
        let proposal = try #require(try await fixture.proposals.all(at: NativeAgentFixture.instant).first)
        try await fixture.proposals.reject(proposal, at: NativeAgentFixture.instant)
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
        let proposal = try #require(try await fixture.proposals.all(at: NativeAgentFixture.instant).first)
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
        #expect(try await fixture.proposals.find(proposal.id, at: NativeAgentFixture.instant)?.state == .waiting)
    }

    @Test func aGrantHoldsAtMostFiftyWaitingProposals() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .propose)
        for index in 0..<49 {
            let call = NativeAgentFixture.add(
                NativeAgentFixture.row("\(index + 1)", day: 1 + index % 28, account: unit))
            _ = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        }
        let another = fixture.writer(level: .propose)
        let last = NativeAgentFixture.add(NativeAgentFixture.row("998", account: unit))
        let next = NativeAgentFixture.add(NativeAgentFixture.row("999", account: unit))
        async let left = NativeAgentFixture.call(server, "add_records", last)
        async let right = NativeAgentFixture.call(another, "add_records", next)
        let results = try await [left, right]
        #expect(results.compactMap(\.value).count == 1)
        let failure = try #require(results.compactMap(\.failure).first)
        #expect(failure["code"] == "rate")
        #expect(failure["message"]?.text?.contains("50 proposals") == true)
        #expect(try await fixture.proposals.all(at: NativeAgentFixture.instant).count == 50)
    }

    @Test func revokeStopsAWriteAlreadyAdmittedByTheServer() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let now = NativeAgentFixture.instant
        let server = NativeAgentServer(
            version: "test", instructions: "", tools: NativeAgentWriteTools.tools(fixture.book)
        ) {
            () async throws(NativeAgentRefusal) in
            do {
                _ = try fixture.grants.grant(id: fixture.grant)
                try await fixture.proposals.revoke(grant: fixture.grant, at: now)
            } catch {
                throw NativeAgentRefusal(reason: "setup")
            }
            return .propose
        }
        let call = NativeAgentFixture.add(NativeAgentFixture.row("12", account: unit))
        let response = try await NativeAgentFixture.call(server, "add_records", call)
        #expect(response.failure?["code"] == "forbidden")
        #expect(try await fixture.proposals.all(at: now).isEmpty)
        #expect(try await fixture.records(fixture.server()).isEmpty)
    }

    @Test func approvalRechecksTheGrantWhenRevocationDidNotFinishUpdatingTheQueue() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let now = NativeAgentFixture.instant
        let server = fixture.writer(level: .propose)
        let call = NativeAgentFixture.add(NativeAgentFixture.row("3", account: unit))
        _ = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        let proposal = try #require(try await fixture.proposals.all(at: now).first)
        try fixture.grants.revoke(fixture.grant, at: now)
        await #expect(throws: DomainValidationError.conflict) {
            try await NativeAgentProposalReview.approve(
                proposal, store: fixture.proposals,
                repository: fixture.repository, at: now)
        }
        #expect(try await fixture.proposals.find(proposal.id, at: now)?.state == .rejected)
        #expect(try await fixture.records(server).isEmpty)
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
        let waiting = try #require(try await store.all(at: now).first)
        try await store.revoke(grant: fixture.grant, at: now)
        #expect(try await store.all(at: now).allSatisfy { $0.state == .rejected })
        #expect(try await store.all(at: now.addingTimeInterval(6 * 86_400)).count == 2)
        let later = now.addingTimeInterval(7 * 86_400)
        let reader = fixture.server(tools: NativeAgentWriteTools.tools(fixture.book(at: later)))
        #expect(try await Self.proposals(reader).isEmpty)
        let files = try FileManager.default.contentsOfDirectory(
            atPath: fixture.folder.appending(path: "Proposals").path)
        #expect(files.isEmpty)
        #expect(try await store.all(at: now).isEmpty)
        await #expect(throws: DomainValidationError.conflict) {
            try await store.reject(waiting, at: now)
        }
    }
}
