import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite struct NativeHistoryStageTests {
    @Test func agentStagesRowsWithoutChangingTheBook() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let reply = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "sources": [NativeAgentFixture.source(account: cash)],
                    "rows": .array(NativeAgentFixture.lines(300, account: cash)),
                ]
            ).value)
        #expect(UUID(uuidString: reply["importId"]?.text ?? "") != nil)
        let rows = try #require(reply["rows"]?.items)
        #expect(rows.count == 300)
        #expect(rows.allSatisfy { $0["state"] == "staged" })
        #expect(reply["total"] == 300)
        #expect(try await fixture.records(server).isEmpty)
        let schemas = try await NativeAgentFixture.schemas(server)
        #expect(NativeAgentFixture.conforms(reply, to: try #require(schemas["history_stage"])))
    }

    @Test func editGrantStagesRowsForReview() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian(level: .edit)
        let reply = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "sources": [NativeAgentFixture.source(account: cash)],
                    "rows": .array(NativeAgentFixture.lines(2, account: cash)),
                ]
            ).value)
        #expect(try await fixture.records(server).isEmpty)
        let listed = try #require(try await NativeAgentFixture.call(server, "proposals").value)
        let imports = try #require(listed["imports"]?.items)
        #expect(imports.count == 1)
        #expect(imports.first?["id"] == reply["importId"])
        #expect(imports.first?["state"] == "open")
        #expect(imports.first?["rows"] == 2)
        let schemas = try await NativeAgentFixture.schemas(server)
        #expect(NativeAgentFixture.conforms(listed, to: try #require(schemas["proposals"])))
    }

    @Test func readGrantCannotStage() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let failure = try #require(
            try await NativeAgentFixture.stage(
                fixture.historian(level: .read),
                [
                    "sources": [NativeAgentFixture.source(account: cash)],
                    "rows": .array(NativeAgentFixture.lines(1, account: cash)),
                ]
            ).failure)
        #expect(failure["code"] == "forbidden")
    }

    @Test func rowsFailOneByOne() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        var rows = NativeAgentFixture.lines(99, account: cash)
        rows.insert(NativeAgentFixture.line("bad", amount: "12,5O", account: cash), at: 40)
        rows.append(NativeAgentFixture.line("other", account: cash, source: "Phone"))
        rows.append(
            NativeAgentFixture.line(
                "quote", account: cash, extra: ["quote": .string(String(repeating: "q", count: 201))]))
        rows.append(NativeAgentFixture.line("transfer", account: cash, extra: ["kind": "transfer"]))
        rows.append(NativeAgentFixture.line("category", account: cash, extra: ["category": "Travel"]))
        let reply = try #require(
            try await NativeAgentFixture.stage(
                fixture.historian(), ["sources": [NativeAgentFixture.source(account: cash)], "rows": .array(rows)]
            ).value)
        let states = try #require(reply["rows"]?.items)
        let failed = Dictionary(
            states.filter { $0["state"] == "notStaged" }.compactMap { row -> (String, String)? in
                guard let reference = row["reference"]?.text, let field = row["field"]?.text else { return nil }
                return (reference, field)
            }, uniquingKeysWith: { first, _ in first })
        #expect(
            failed == [
                "bad": "amount", "other": "source", "quote": "quote", "transfer": "toAccount", "category": "category",
            ])
        #expect(reply["total"] == 99)
    }

    @Test func refundRowIsMoneyInAndNoDuplicateOfItsPurchase() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let setUp = try await fixture.setUp()
        let cash = setUp.unit.account.id.rawValue.uuidString
        let groceries = NativeAgentJSON.string(setUp.category.id.rawValue.uuidString)
        let statement = NativeAgentFixture.source(
            account: cash, extra: ["currency": "EUR", "openingBalance": "100.00", "closingBalance": "100.00"])
        let reply = try #require(
            try await NativeAgentFixture.stage(
                fixture.historian(),
                [
                    "sources": [statement],
                    "rows": [
                        NativeAgentFixture.line("st-1", amount: "21.00", account: cash, extra: ["category": groceries]),
                        NativeAgentFixture.line(
                            "st-2", amount: "21.00", account: cash,
                            extra: ["kind": "refund", "category": groceries, "inferred": ["kind"]]),
                    ],
                ]
            ).value)
        #expect(reply["rows"]?.items?.map { $0["state"] } == ["staged", "staged"])
        let check = try await NativeAgentFixture.check(fixture.historian(), try #require(reply["importId"]?.text))
        let bank = try #require(check["balances"]?.items?.first { $0["source"] == "Bank 2024" })
        #expect(bank["explained"] == true)
        let schemas = try await NativeAgentFixture.schemas(fixture.historian())
        #expect(NativeAgentFixture.conforms(reply, to: try #require(schemas["history_stage"])))
    }

    @Test func combiningMarksCountAsBytes() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let marked = "е" + String(repeating: "\u{301}", count: 450)
        let full = { (characters: Int) in String(repeating: "е\u{301}", count: characters) }
        #expect(marked.count == 1 && marked.utf8.count == 902)
        let over = { (bytes: Int) in "a" + String(repeating: "\u{301}", count: bytes / 2) }
        let rows: [NativeAgentJSON] = [
            NativeAgentFixture.line("quote", account: cash, extra: ["quote": .string(over(800))]),
            NativeAgentFixture.line("payee", account: cash, extra: ["payee": .string(over(400))]),
            NativeAgentFixture.line("note", account: cash, extra: ["note": .string(over(2000))]),
            NativeAgentFixture.line(over(400), account: cash),
            NativeAgentFixture.line(
                "transfer", account: cash, extra: ["kind": "transfer", "toAccount": .string(over(240))]),
            NativeAgentFixture.line(
                full(100), account: cash,
                extra: ["quote": .string(full(200)), "payee": .string(full(100)), "note": .string(full(500))]),
        ]
        let reply = try #require(
            try await NativeAgentFixture.stage(
                fixture.historian(), ["sources": [NativeAgentFixture.source(account: cash)], "rows": .array(rows)]
            ).value)
        let states = try #require(reply["rows"]?.items)
        #expect(states.map { $0["field"]?.text } == ["quote", "payee", "note", "reference", "toAccount", nil])
        let limits = ["800 bytes", "400 bytes", "2000 bytes", "400 bytes", "240 bytes"]
        #expect(zip(states, limits).allSatisfy { $0["reason"]?.text?.contains($1) == true })
        #expect(states.last?["state"] == "staged")

        let label = try #require(
            try await NativeAgentFixture.stage(
                fixture.historian(), ["sources": [NativeAgentFixture.source("B" + marked, account: cash)]]
            ).failure)
        #expect(label["message"]?.text?.contains("sources[0].label") == true)
        #expect(label["message"]?.text?.contains("240 bytes") == true)
        let plan = try #require(
            try await NativeAgentFixture.stage(
                fixture.historian(),
                ["categories": [.object(["key": "food", "name": .string(over(160))])]]
            ).failure)
        #expect(plan["message"]?.text?.contains("160 bytes") == true)
    }

    @Test func historyEndsAtTheOpening() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let unit = try await fixture.setUp().unit
        let cash = unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let reply = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "sources": [NativeAgentFixture.source(account: cash)],
                    "rows": [
                        NativeAgentFixture.line("before", date: "2026-08-31", account: cash),
                        NativeAgentFixture.line("on", date: "2026-09-01", account: cash),
                        NativeAgentFixture.line("moved", date: "2026-08-15", account: cash),
                    ],
                ]
            ).value)
        let states = try #require(reply["rows"]?.items)
        #expect(states.map { $0["state"] } == ["staged", "notStaged", "staged"])
        let reason = try #require(states[1]["reason"]?.text)
        #expect(reason.contains("2026-09-01") && reason.contains("add_records"))
        try await move(unit, to: FinancialDate(year: 2026, month: 8, day: 1), fixture: fixture)
        let id = try #require(reply["importId"]?.text)
        _ = try await NativeAgentFixture.submit(server, id)
        let uuid = try #require(UUID(uuidString: id))
        let content = try #require(try await fixture.book.imports.find(uuid))
        let review = try NativeHistoryImportReview(
            content, decision: .init(state: .submitted, resolvedAt: NativeAgentFixture.instant),
            book: try await fixture.ledger())
        #expect(review.rows.map(\.state) == [.notAddable, .notAddable])
        let opening = try FinancialDate(year: 2026, month: 8, day: 1)
        #expect(review.rows.map(\.conflictingOpening) == [opening, opening])
        let check = try await NativeAgentFixture.check(server, id)
        let blocked = try #require(check["notIncluded"]?.items)
        #expect(blocked.map { $0["reference"] } == ["before", "moved"])
        #expect(blocked.allSatisfy { $0["reason"]?.text?.contains("2026-08-01") == true })
    }

    @Test func movingTheOpeningBeforeApprovedHistoryKeepsTheBalance() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let unit = try await fixture.setUp().unit
        let cash = unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let stage = try await NativeAgentFixture.stage(
            server,
            [
                "sources": [NativeAgentFixture.source(account: cash)],
                "rows": [NativeAgentFixture.line("row", amount: "55.00", account: cash)],
            ])
        let id = try #require(stage.value?["importId"]?.text)
        _ = try await NativeAgentFixture.submit(server, id)
        try await fixture.approve(id)
        try await move(unit, to: FinancialDate(year: 2024, month: 1, day: 1), fixture: fixture)
        let book = try await fixture.ledger()
        let opening = try #require(book.openings.first { $0.accountUnit.id == unit.id })
        let ref = opening.accountUnit
        let expected = try Money("500", currency: .eur)
        #expect(book.events.count == 1)
        #expect(try book.balance(for: ref, asOf: fixture.today).basis == .anchored(expected))
        #expect(try LedgerBalance.asOf(fixture.today, opening: opening, events: book.events) == .anchored(expected))
        #expect(try NativeRecordListing.statement(ref, book: book, through: fixture.today).closing == expected)
        #expect(try NativeBalanceHistory.make(book: book, unit: ref, today: fixture.today).latest?.balance == expected)
    }

    @Test func transferCreatesOnlyItsDeclaredDestination() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let unit = try await fixture.setUp().unit
        let cash = unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let stage = try await NativeAgentFixture.stage(
            server,
            [
                "accounts": [["key": "old-card", "name": "Old card", "currency": "EUR", "type": "credit"]],
                "sources": [NativeAgentFixture.source(account: cash)],
                "rows": [
                    NativeAgentFixture.line(
                        "internal", account: cash, extra: ["kind": "transfer", "toAccount": "old-card"]),
                    NativeAgentFixture.line(
                        "external", amount: "10.00", account: cash,
                        extra: ["kind": "transfer", "toAccount": "Other bank"]),
                ],
            ])
        let id = try #require(stage.value?["importId"]?.text)
        _ = try await NativeAgentFixture.submit(server, id)
        try await fixture.approve(id)
        let book = try await fixture.ledger()
        #expect(book.accounts.count == 2)
        let card = try #require(book.accounts.first { $0.name == "Old card" })
        #expect(card.metadata.state == .archived)
        #expect(card.type == .credit)
        let destination = try #require(book.units.first { $0.account.id == card.id })
        #expect(destination.currency == .eur)
        let transfer = try #require(book.events.first { $0.components.first?.purpose == .transferPrincipal })
        #expect(transfer.movements.map { $0.accountUnit.id } == [unit.id, destination.id])
        let outside = try #require(book.events.first { $0.components.first?.purpose == .expense })
        #expect(outside.movements.count == 1)
        #expect(outside.content.annotations.excludedFromReports)
    }

    @Test func plannedCurrencyAppliesToBothSidesBeforeStaging() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let server = fixture.historian()
        let stage = try await NativeAgentFixture.stage(
            server,
            [
                "accounts": [
                    ["key": "old", "name": "Old card", "currency": "EUR"],
                    ["key": "other", "name": "Other card", "currency": "USD"],
                ],
                "sources": [NativeAgentFixture.source(account: "old")],
                "rows": [
                    NativeAgentFixture.line("wrong", account: "old", extra: ["currency": "USD"]),
                    NativeAgentFixture.line("also-wrong", account: "old", extra: ["currency": "USD"]),
                    NativeAgentFixture.line(
                        "transfer", account: "old", extra: ["kind": "transfer", "toAccount": "other"]),
                    NativeAgentFixture.line("right", account: "old"),
                ],
            ])
        let rows = try #require(stage.value?["rows"]?.items)
        #expect(rows.map { $0["state"] } == ["notStaged", "notStaged", "notStaged", "staged"])
        #expect(rows.prefix(3).allSatisfy { $0["field"] == "currency" })
        let id = try #require(stage.value?["importId"]?.text)
        _ = try await NativeAgentFixture.submit(server, id)
        try await fixture.approve(id)
        let book = try await fixture.ledger()
        #expect(book.events.count == 1)
        let old = try #require(book.accounts.first { $0.name == "Old card" })
        #expect(book.units.first { $0.account.id == old.id }?.currency == .eur)
    }

    @Test func callsKeepTheLimits() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let source: NativeAgentJSON = [NativeAgentFixture.source(account: cash)]
        let over = try #require(
            try await NativeAgentFixture.stage(
                server, ["sources": source, "rows": .array(NativeAgentFixture.lines(501, account: cash))]
            ).failure)
        #expect(over["code"] == "invalid")
        #expect(over["message"]?.text?.contains("500") == true)
        let listed = try #require(try await NativeAgentFixture.call(server, "proposals").value)
        #expect(listed["imports"]?.items?.isEmpty == true)
        var ids: [NativeAgentJSON] = []
        for _ in 0..<3 {
            let reply = try await NativeAgentFixture.stage(
                server, ["sources": source, "rows": .array(NativeAgentFixture.lines(1, account: cash))])
            ids.append(try #require(reply.value?["importId"]))
        }
        let fourth = try #require(
            try await NativeAgentFixture.stage(
                server, ["sources": source, "rows": .array(NativeAgentFixture.lines(1, account: cash))]
            ).failure)
        #expect(fourth["code"] == "rate")
        #expect(Set(fourth["items"]?.items ?? []) == Set(ids))
    }

    @Test func submittedImportTakesNoRowsAndMasksDigits() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let card: [String: NativeAgentJSON] = [
            "quote": "Card 4111111111111111 paid 12.50", "note": "Card 4111 1111 1111 1111, order 20240310",
        ]
        let reply = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "sources": [NativeAgentFixture.source(account: cash)],
                    "rows": [NativeAgentFixture.line("card", account: cash, extra: card)],
                ]
            ).value)
        let id = try #require(reply["importId"]?.text)
        let uuid = try #require(UUID(uuidString: id))
        let content = try #require(try await fixture.book.imports.find(uuid))
        #expect(content.rows.first?.quote == "Card ****1111 paid 12.50")
        #expect(content.rows.first?.note == "Card ****1111, order 20240310")
        let submitted = try #require(try await NativeAgentFixture.submit(server, id).value)
        #expect(submitted["state"] == "submitted")
        #expect(try await NativeAgentFixture.submit(server, id).value?["state"] == "submitted")
        let late = try #require(
            try await NativeAgentFixture.stage(
                server, ["importId": .string(id), "rows": [NativeAgentFixture.line("late", account: cash)]]
            ).failure)
        #expect(late["code"] == "conflict")
        #expect(late["message"]?.text?.contains("submitted") == true)
    }

    private func move(_ unit: AccountUnit, to date: FinancialDate, fixture: NativeAgentFixture) async throws {
        let read = try await fixture.repository.read(spaceID: fixture.space)
        let old = try #require(read.ledger.openings.first { $0.accountUnit.id == unit.id })
        let moved = try AccountOpening(id: old.id, metadata: old.metadata, unit: unit, amount: old.amount, date: date)
        let expected = ExpectedLedgerRevision(
            target: .opening(.init(spaceID: fixture.space, id: old.id)), revision: old.metadata.revision)
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "move", expectedRevisions: [expected]),
            operations: [.opening(moved)], authorDeviceID: UUID())
        _ = try await fixture.repository.commit(command, expectedBasis: read.basis, at: NativeAgentFixture.instant)
    }
}

@Suite struct NativeHistoryOwnershipTests {
    @Test func importIdentifierCannotReplaceAnotherBooksRows() async throws {
        let first = try NativeAgentFixture()
        defer { first.remove() }
        let second = try NativeAgentFixture()
        defer { second.remove() }
        let cash = try await first.setUp().unit.account.id.rawValue.uuidString
        let other = try await second.setUp().unit.account.id.rawValue.uuidString
        let grant = try first.grants.issue(
            name: "Second", scope: .readAndEdit, lifetime: .days(30), book: second.space.rawValue,
            at: NativeAgentFixture.instant
        ).grant.id
        let book = NativeAgentBook(
            repository: second.repository, space: second.space, grant: grant, agent: "Second",
            device: NativeAgentFixture.device, proposals: first.proposals, today: { second.today },
            now: { NativeAgentFixture.instant })
        let server = second.server(level: .propose, tools: NativeHistoryTools.tools(book))
        let id = UUID()
        _ = try #require(
            try await NativeAgentFixture.stage(
                first.historian(),
                [
                    "sources": [NativeAgentFixture.source(account: cash)],
                    "rows": [NativeAgentFixture.line("a", account: cash)],
                ], operation: id
            ).value)
        let failure = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "sources": [NativeAgentFixture.source(account: other)],
                    "rows": [NativeAgentFixture.line("b", account: other)],
                ], operation: id
            ).failure)
        #expect(failure["code"] == "forbidden")
        let original = try #require(try await first.book.imports.find(id))
        #expect(original.header.book == first.space.rawValue)
        #expect(original.rows.map(\.reference) == ["a"])
        #expect(try await book.imports.all(book: second.space.rawValue).isEmpty)
    }

    @Test func operationReplaysAndOtherGrantsAreKeptOut() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let operation = UUID()
        let fields: [String: NativeAgentJSON] = [
            "sources": [NativeAgentFixture.source(account: cash)],
            "rows": .array(NativeAgentFixture.lines(2, account: cash)),
        ]
        let first = try #require(try await NativeAgentFixture.stage(server, fields, operation: operation).value)
        let replay = try #require(try await NativeAgentFixture.stage(server, fields, operation: operation).value)
        #expect(replay == first)
        var changed = fields
        changed["rows"] = .array(NativeAgentFixture.lines(1, account: cash))
        let reused = try #require(try await NativeAgentFixture.stage(server, changed, operation: operation).failure)
        #expect(reused["code"] == "conflict")
        let id = try #require(first["importId"]?.text)
        let today = fixture.today
        let otherGrant = try fixture.grants.issue(
            name: "Other agent", scope: .readAndPropose, lifetime: .days(1), book: fixture.space.rawValue,
            at: NativeAgentFixture.instant)
        let other = NativeAgentBook(
            repository: fixture.repository, space: fixture.space, grant: otherGrant.grant.id, agent: "Other agent",
            device: NativeAgentFixture.device, proposals: fixture.proposals, today: { today },
            now: { NativeAgentFixture.instant })
        let stranger = fixture.server(
            level: .propose, tools: NativeAgentWriteTools.tools(other) + NativeHistoryTools.tools(other))
        let rows = NativeAgentJSON.array(NativeAgentFixture.lines(1, account: cash))
        let staged = try await NativeAgentFixture.stage(stranger, ["importId": .string(id), "rows": rows])
        #expect(staged.failure?["code"] == "forbidden")
        let replayed = try await NativeAgentFixture.stage(stranger, fields, operation: operation)
        #expect(replayed.failure?["code"] == "forbidden")
        let checked = try await NativeAgentFixture.call(stranger, "history_check", #"{"importId":"\#(id)"}"#)
        #expect(checked.failure?["code"] == "forbidden")
        #expect(try await NativeAgentFixture.submit(stranger, id).failure?["code"] == "forbidden")
        let listed = try #require(try await NativeAgentFixture.call(stranger, "proposals").value)
        #expect(listed["imports"]?.items?.contains { $0["id"] == first["importId"] } == false)
    }
}
