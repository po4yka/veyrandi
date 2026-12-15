import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiPersistence

@Suite struct NativeHistoryPartsTests {
    @Test func anAdditionThatStopsIsPartlyAddedThenContinuesAndIsRemoved() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let lines = NativeAgentFixture.lines(600, account: cash)
        let first = try #require(
            try await NativeAgentFixture.stage(
                server,
                ["sources": [NativeAgentFixture.source(account: cash)], "rows": .array(Array(lines.prefix(500)))]
            ).value)
        let id = try #require(first["importId"]?.text)
        _ = try await NativeAgentFixture.stage(
            server, ["importId": .string(id), "rows": .array(Array(lines.suffix(100)))])
        _ = try await NativeAgentFixture.submit(server, id)
        let uuid = try #require(UUID(uuidString: id))
        let store = fixture.book.imports
        try await store.approve(
            uuid, decision: NativeHistoryDecision(state: .approved, resolvedAt: NativeAgentFixture.instant),
            repository: fixture.repository, device: NativeAgentFixture.device)
        #expect(try await store.find(uuid)?.state == .approved)
        #expect(try await fixture.ledger().events.isEmpty)
        try await store.add(uuid, repository: fixture.repository, limit: 1)
        #expect(try await store.find(uuid)?.state == .partlyAdded)
        #expect(try await fixture.ledger().events.count == 500)

        let read = try await fixture.repository.read(spaceID: fixture.space)
        let part = try NativeLedgerJSON.decodeCommand(
            #require(try store.part(1, in: uuid)), units: read.ledger.units)
        _ = try await fixture.repository.commit(part, expectedBasis: read.basis, at: NativeAgentFixture.instant)
        #expect(try await store.find(uuid)?.state == .partlyAdded)

        try await store.add(uuid, repository: fixture.repository)
        #expect(try await store.find(uuid)?.state == .added)
        let added = try await fixture.ledger().events
        #expect(added.count == 600)
        #expect(Set(added.compactMap(\.bankImportRow)).count == 600)

        try await store.remove(
            uuid, repository: fixture.repository, device: NativeAgentFixture.device, at: NativeAgentFixture.instant)
        #expect(try await store.find(uuid)?.state == .removed)
        #expect(try await fixture.ledger().events.allSatisfy { !$0.metadata.state.hasFinancialEffect })
        let listed = try #require(try await NativeAgentFixture.call(server, "proposals").value)
        #expect(listed["imports"]?.items?.first?["state"] == "removed")
        let again = try #require(
            try await NativeAgentFixture.stage(
                server, ["sources": [NativeAgentFixture.source(account: cash)], "rows": .array(Array(lines.prefix(3)))]
            ).value)
        #expect(again["rows"]?.items?.map { $0["state"] } == ["staged", "staged", "staged"])
    }

    @Test(arguments: [false, true])
    func importedCapitalSharesTheTrashGroupAndRecoveryWindow(withRows: Bool) async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let instant = NativeAgentFixture.instant
        func addImport(rows: Bool, value: String) async throws -> UUID {
            var fields: [String: NativeAgentJSON] = [
                "sources": [NativeAgentFixture.source(account: cash)],
                "capital": [["date": "2024-12-31", "currency": "EUR", "netWorth": .string(value)]],
            ]
            if rows { fields["rows"] = [NativeAgentFixture.line("one", account: cash)] }
            let staged = try #require(try await NativeAgentFixture.stage(server, fields).value)
            #expect(staged["capital"]?.items?.first?["state"] == "staged")
            let id = try #require(staged["importId"]?.text)
            _ = try await NativeAgentFixture.submit(server, id)
            try await fixture.approve(id)
            return try #require(UUID(uuidString: id))
        }
        let id = try await addImport(rows: withRows, value: "12400")
        let original = try #require(try await fixture.ledger().capital.snapshots.first)
        try await fixture.book.imports.remove(
            id, repository: fixture.repository, device: NativeAgentFixture.device, at: instant)
        let retained = try #require(try await fixture.book.imports.find(id))
        #expect(retained.state == .removed)
        #expect(retained.header.sources.isEmpty)
        #expect(retained.rows.isEmpty)
        #expect(retained.capital.isEmpty)
        let directory = fixture.folder.appending(path: "Imports").appending(path: id.uuidString)
        let files = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        #expect(Set(files) == ["import.json", "decision.json"])
        let removed = try await fixture.ledger()
        #expect(removed.capital.snapshots.isEmpty)
        #expect(removed.trash.count == 1)
        let entry = try #require(removed.trash.first)
        #expect(entry.priorEvents.count == (withRows ? 1 : 0))
        #expect(entry.snapshots.map(\.id) == [original.id])
        let decoded = try LedgerArchive.decode(LedgerArchive.encode(removed), spaceID: fixture.space)
        #expect(decoded == removed)
        func restore(_ book: LedgerBook, at date: Date) throws -> LedgerBook {
            let command = try NativeRecordActions.restore(
                .init(spaceID: fixture.space, id: entry.group.id), book: book,
                deviceID: NativeAgentFixture.device, operationID: UUID(), at: date)
            return try book.applying(command, at: date).book
        }
        let restored = try restore(decoded, at: entry.group.purgeAfter.addingTimeInterval(-1))
        #expect(restored.capital.snapshots.first?.netWorth == original.netWorth)
        #expect(restored.events.filter(\.metadata.state.isActive).count == entry.priorEvents.count)
        #expect(restored.trash.isEmpty)
        #expect(throws: DomainValidationError.expired) { try restore(decoded, at: entry.group.purgeAfter) }
        let purged = try decoded.purgingExpiredTrash(at: entry.group.purgeAfter)
        #expect(purged.trash.isEmpty)
        #expect(purged.events.isEmpty)
        let target = LedgerEntityReference.capitalSnapshot(.init(spaceID: fixture.space, id: original.id))
        #expect(purged.metadata(for: target) == nil)
        #expect(purged.revisions.allSatisfy { $0.target != target })
        #expect(
            purged.journal.allSatisfy { record in
                guard case .committed(let affected) = record.result.outcome else { return true }
                return !affected.contains(target)
            })
        _ = try await addImport(rows: false, value: "9900")
        let replaced = try await fixture.ledger()
        #expect(throws: DomainValidationError.conflict) { try restore(replaced, at: instant) }
        #expect(replaced.capital.snapshots.map(\.netWorth) == [try Money("9900", currency: .eur)])
        #expect(replaced.events.allSatisfy { !$0.metadata.state.hasFinancialEffect })
    }

    @Test(arguments: [false, true])
    func restoredImportCanBeRemovedAgain(capitalOnly: Bool) async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let instant = NativeAgentFixture.instant
        let server = fixture.historian()
        var fields: [String: NativeAgentJSON] = ["sources": [NativeAgentFixture.source(account: cash)]]
        if capitalOnly {
            fields["capital"] = [["date": "2024-12-31", "currency": "EUR", "netWorth": "12400"]]
        } else {
            fields["rows"] = [NativeAgentFixture.line("one", account: cash)]
        }
        let staged = try #require(try await NativeAgentFixture.stage(server, fields).value)
        let identifier = try #require(staged["importId"]?.text)
        let id = try #require(UUID(uuidString: identifier))
        _ = try await NativeAgentFixture.submit(server, identifier)
        try await fixture.approve(identifier)
        let store = fixture.book.imports
        try await store.remove(id, repository: fixture.repository, device: NativeAgentFixture.device, at: instant)
        let read = try await fixture.repository.read(spaceID: fixture.space)
        let cached = try #require(try await store.summaries(book: fixture.space.rawValue).first)
        #expect(cached.state == .removed)
        let group = try #require(read.ledger.trash.first?.group)
        let restore = try NativeRecordActions.restore(
            .init(spaceID: fixture.space, id: group.id), book: read.ledger, deviceID: NativeAgentFixture.device,
            operationID: UUID(), at: instant)
        let restored = try await fixture.repository.commit(restore, expectedBasis: read.basis, at: instant)
        #expect(cached.current(in: restored.read.ledger).state == .added)
        #expect(try await store.find(id)?.state == .added)
        #expect(try await store.summaries(book: fixture.space.rawValue).first?.state == .added)
        try await store.remove(id, repository: fixture.repository, device: NativeAgentFixture.device, at: instant)
        #expect(try await store.all(book: fixture.space.rawValue).first?.state == .removed)
        let removed = try await fixture.ledger()
        #expect(removed.trash.count == 1)
        #expect(removed.capital.snapshots.isEmpty)
        #expect(!removed.events.contains { $0.metadata.state.hasFinancialEffect })
    }

    @Test(arguments: ["before", "committed", "purged"])
    func interruptedRemovalChecksTheLedgerBeforeReturningHistory(_ interruption: String) async throws {
        let instant = NativeAgentFixture.instant
        let clock = ConnectorTestClock(instant)
        let fixture = try NativeAgentFixture(clock: { clock.read() })
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let staged = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "sources": [NativeAgentFixture.source(account: cash)],
                    "rows": [NativeAgentFixture.line("one", account: cash)],
                    "capital": [["date": "2024-12-31", "currency": "EUR", "netWorth": "12400"]],
                ]
            ).value)
        let id = try #require(staged["importId"]?.text)
        let uuid = try #require(UUID(uuidString: id))
        _ = try await NativeAgentFixture.submit(server, id)
        let store = fixture.book.imports
        try await store.approve(
            uuid, decision: .init(state: .approved, resolvedAt: instant),
            repository: fixture.repository, device: NativeAgentFixture.device)
        let partial = interruption == "committed"
        try await store.add(uuid, repository: fixture.repository, limit: partial ? 1 : nil)
        let principal = try await fixture.repository.read(spaceID: fixture.space).basis.principal
        let failure: LedgerCommitStage = interruption == "before" ? .beforeSave : .afterSaveBeforeAcknowledgement
        let interrupted = try SwiftDataLedgerRepository(
            storeURL: fixture.folder.appending(path: "ledger.sqlite"), spaceID: fixture.space,
            localOwner: LocalIdentity(id: principal, displayName: "Local owner"),
            commitObserver: { if $0 == failure { throw CocoaError(.fileWriteUnknown) } }, clock: { clock.read() })
        let result = await #expect(throws: NativeAgentToolError.self) {
            try await store.remove(uuid, repository: interrupted, device: NativeAgentFixture.device, at: instant)
        }
        #expect(result?.code == .unavailable)
        if interruption == "purged" {
            let entry = try #require(try await fixture.ledger().trash.first)
            clock.advance(to: entry.group.purgeAfter.addingTimeInterval(1))
            #expect(try await fixture.ledger().trash.isEmpty)
        }
        let reopened = fixture.book.imports
        if interruption == "before" {
            let available = try #require(try await reopened.find(uuid))
            #expect(available.state == .added)
            #expect(available.rows.count == 1)
            #expect(available.capital.count == 1)
            #expect(try reopened.part(0, in: uuid) != nil)
            try await reopened.remove(
                uuid, repository: fixture.repository, device: NativeAgentFixture.device, at: instant)
        } else {
            let reply = try await NativeAgentFixture.check(server, id)
            #expect(reply["state"] == "removed")
            #expect(reply["capital"]?.items?.isEmpty == true)
            #expect(reply["notIncluded"]?.items?.isEmpty == true)
            #expect(reply["totals"]?.items?.isEmpty == true)
        }
        let removed = try #require(try await reopened.find(uuid))
        #expect(removed.state == .removed)
        #expect(removed.rows.isEmpty)
        #expect(removed.capital.isEmpty)
        #expect(removed.header.sources.isEmpty)
        #expect(try reopened.part(0, in: uuid) == nil)
        #expect(try reopened.part(1, in: uuid) == nil)
    }

    @Test func anApprovalNeedsAKnownSubmittedImport() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let store = fixture.book.imports
        let decision = NativeHistoryDecision(state: .approved, resolvedAt: NativeAgentFixture.instant)
        let unknown = await #expect(throws: NativeAgentToolError.self) {
            try await store.approve(
                UUID(), decision: decision, repository: fixture.repository, device: NativeAgentFixture.device)
        }
        #expect(unknown?.code == .invalid)

        let uuid = try await Self.submitted(fixture, rows: NativeAgentFixture.lines(2, account: cash))
        try await store.reject(uuid, at: NativeAgentFixture.instant)
        let rejected = await #expect(throws: NativeAgentToolError.self) {
            try await store.approve(
                uuid, decision: decision, repository: fixture.repository, device: NativeAgentFixture.device)
        }
        #expect(rejected?.code == .conflict)
        #expect(try await store.find(uuid)?.state == .rejected)
        #expect(try await fixture.ledger().events.isEmpty)
    }

    @Test func anApprovalThatExcludesEverySourceIsAddedWithNoRecord() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let store = fixture.book.imports
        let uuid = try await Self.submitted(fixture, rows: NativeAgentFixture.lines(3, account: cash))
        let rows = try await store.approve(
            uuid,
            decision: NativeHistoryDecision(
                state: .approved, resolvedAt: NativeAgentFixture.instant, excludedSources: ["Bank 2024"]),
            repository: fixture.repository, device: NativeAgentFixture.device)
        #expect(rows == nil)
        try await store.add(uuid, repository: fixture.repository)
        #expect(try await store.find(uuid)?.state == .added)
        #expect(try await fixture.ledger().events.isEmpty)
    }

    @Test(arguments: [0, 1])
    func aMissingPartAllowsRemovalOfOnlyTheCommittedRows(completed: Int) async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let store = fixture.book.imports
        let server = fixture.historian()
        let staged = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "sources": [NativeAgentFixture.source(account: cash)],
                    "rows": .array(NativeAgentFixture.lines(3, account: cash)),
                    "capital": [["date": "2024-12-31", "currency": "EUR", "netWorth": "12400"]],
                ]
            ).value)
        let id = try #require(staged["importId"]?.text)
        let uuid = try #require(UUID(uuidString: id))
        _ = try await NativeAgentFixture.submit(server, id)
        let before = try await fixture.ledger()
        try await store.approve(
            uuid, decision: NativeHistoryDecision(state: .approved, resolvedAt: NativeAgentFixture.instant),
            repository: fixture.repository, device: NativeAgentFixture.device)
        try FileManager.default.removeItem(
            at: fixture.folder.appending(path: "Imports/\(uuid.uuidString)/parts/\(completed).json"))
        let missing = await #expect(throws: NativeAgentToolError.self) {
            try await store.add(uuid, repository: fixture.repository)
        }
        #expect(missing?.code == .unavailable)
        let expected: NativeHistoryImport.State = completed == 0 ? .approved : .partlyAdded
        #expect(try await store.find(uuid)?.state == expected)
        try await store.remove(
            uuid, repository: fixture.repository, device: NativeAgentFixture.device, at: NativeAgentFixture.instant)
        #expect(try await store.find(uuid)?.state == .removed)
        let after = try await fixture.ledger()
        if completed == 0 {
            #expect(after == before)
        } else {
            #expect(after.trash.count == 1)
            #expect(after.trash.first?.priorEvents.count == 3)
            #expect(after.capital.snapshots.isEmpty)
        }
    }

    @Test func theSummariesListEachImportOfTheBookWithItsState() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let store = fixture.book.imports
        let uuid = try await Self.submitted(fixture, rows: NativeAgentFixture.lines(2, account: cash))
        let summaries = try await store.summaries(book: fixture.space.rawValue)
        #expect(summaries.map(\.header.id) == [uuid])
        #expect(summaries.map(\.state) == [.submitted])
        #expect(try await store.summaries(book: UUID()).isEmpty)
    }

    @Test func revocationRejectsWaitingHistoryAndPreservesAlreadyApprovedHistory() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let waiting = try await Self.submitted(fixture, rows: NativeAgentFixture.lines(2, account: cash))
        let approved = try await Self.submitted(
            fixture, rows: [NativeAgentFixture.line("other", account: cash)])
        let store = fixture.book.imports
        let decision = NativeHistoryDecision(state: .approved, resolvedAt: NativeAgentFixture.instant)
        try await store.approve(
            approved, decision: decision, repository: fixture.repository, device: NativeAgentFixture.device)
        let grant = try fixture.grants.grant(id: fixture.grant)
        try await store.revoke(grant, proposals: fixture.proposals, at: NativeAgentFixture.instant)
        #expect(try await store.find(waiting)?.state == .rejected)
        await #expect(throws: NativeAgentToolError.self) {
            try await store.approve(
                waiting, decision: decision, repository: fixture.repository, device: NativeAgentFixture.device)
        }
        #expect(try await fixture.ledger().events.isEmpty)
        try await store.add(approved, repository: fixture.repository)
        #expect(try await store.find(approved)?.state == .added)
        #expect(try await fixture.ledger().events.count == 1)
    }

    @Test func approvalRefusesExpiredHistoryAndLeavesTheBookUntouched() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let waiting = try await Self.submitted(fixture, rows: NativeAgentFixture.lines(2, account: cash))
        let expiry = try fixture.grants.grant(id: fixture.grant).expiresAt
        let store = fixture.book(at: expiry).imports
        let rejection = await #expect(throws: NativeAgentToolError.self) {
            try await store.approve(
                waiting, decision: .init(state: .approved, resolvedAt: expiry),
                repository: fixture.repository, device: NativeAgentFixture.device)
        }
        #expect(rejection?.code == .conflict)
        #expect(try await store.find(waiting)?.state == .rejected)
        #expect(try await fixture.ledger().events.isEmpty)
    }

    private static func submitted(_ fixture: NativeAgentFixture, rows: [NativeAgentJSON]) async throws -> UUID {
        let server = fixture.historian()
        let account = try #require(rows.first?["account"])
        let staged = try #require(
            try await NativeAgentFixture.stage(
                server, ["sources": [NativeAgentFixture.source(account: account.text ?? "")], "rows": .array(rows)]
            ).value)
        let id = try #require(staged["importId"]?.text)
        _ = try await NativeAgentFixture.submit(server, id)
        return try #require(UUID(uuidString: id))
    }
}
