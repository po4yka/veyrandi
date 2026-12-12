import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite struct NativeHistoryApprovalTests {
    @Test func sameSourceLineIsAddedOneTime() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let rows = NativeAgentJSON.array(NativeAgentFixture.lines(300, account: cash))
        let first = try #require(
            try await NativeAgentFixture.stage(
                server, ["sources": [NativeAgentFixture.source(account: cash)], "rows": rows]
            ).value)
        let id = try #require(first["importId"]?.text)
        let again = try #require(
            try await NativeAgentFixture.stage(server, ["importId": .string(id), "rows": rows]).value)
        #expect(again["total"] == 300)
        #expect(again["rows"]?.items?.allSatisfy { $0["state"] == "notStaged" } == true)
        _ = try await NativeAgentFixture.submit(server, id)
        let imported = try #require(try await fixture.approve(id))
        #expect(try await fixture.ledger().events.count == 300)
        let record = try #require(
            try await fixture.ledger().events.first { $0.origin?.imported?.sourceLabel == "Bank 2024" })
        let line = NativeAgentFixture.line("line-0", date: "2024-01-01", amount: "1.00", account: cash)
        let next = try #require(
            try await NativeAgentFixture.stage(
                server, ["sources": [NativeAgentFixture.source(account: cash)], "rows": [line]]
            ).value)
        let reason = try #require(next["rows"]?.items?.first?["reason"]?.text)
        #expect(next["rows"]?.items?.first?["state"] == "notStaged")
        #expect(reason.contains("record"))
        #expect(try await fixture.ledger().events.contains { reason.contains($0.id.rawValue.uuidString) })
        #expect(record.origin?.imported?.id.uuidString == id)
        let ledger = try await fixture.ledger()
        let undo = try NativeImportCommand.undo(
            imported, book: ledger, deviceID: NativeAgentFixture.device, operationID: UUID(),
            at: NativeAgentFixture.instant)
        _ = try await fixture.repository.commit(
            undo, expectedBasis: try await fixture.repository.read(spaceID: fixture.space).basis,
            at: NativeAgentFixture.instant)
        let restaged = try #require(
            try await NativeAgentFixture.stage(server, ["importId": next["importId"] ?? .null, "rows": [line]]).value)
        #expect(restaged["rows"]?.items?.first?["state"] == "staged")
    }

    @Test func likelyDuplicatesAreStagedApart() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let reply = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "sources": [
                        NativeAgentFixture.source("Phone", kind: "message", account: cash),
                        NativeAgentFixture.source(account: cash),
                    ],
                    "rows": [
                        NativeAgentFixture.line("sms-1", account: cash, source: "Phone"),
                        NativeAgentFixture.line("st-1", account: cash),
                        NativeAgentFixture.line(
                            "sms-2", date: "2024-03-11", account: cash, source: "Phone",
                            extra: ["allowDuplicate": true]),
                        NativeAgentFixture.line("st-2", date: "2024-03-11", account: cash),
                    ],
                ]
            ).value)
        let states = try #require(reply["rows"]?.items)
        #expect(states.map { $0["state"] } == ["possibleDuplicate", "staged", "staged", "staged"])
        #expect(states[0]["match"]?["kind"] == "row")
        #expect(states[0]["match"]?["source"] == "Bank 2024")
        #expect(states[0]["match"]?["reference"] == "st-1")
        #expect(states[2]["includedByAgent"] == true)
        let id = try #require(reply["importId"]?.text)
        _ = try await NativeAgentFixture.submit(server, id)
        try await fixture.approve(id)
        #expect(try await fixture.ledger().events.count == 3)
    }

    @Test func approvedPlanAddsAnArchivedAccountWithoutBalance() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let unit = try await fixture.setUp().unit
        let server = fixture.historian()
        var rows = NativeAgentFixture.lines(3, account: "old-card")
        rows += NativeAgentFixture.lines(2_000, account: unit.account.id.rawValue.uuidString, source: "Cash 2024")
            .map { row in
                var fields = row.objectValue
                fields["category"] = "food"
                return .object(fields)
            }
        let declarations: [String: NativeAgentJSON] = [
            "accounts": [["key": "old-card", "name": "Old card", "currency": "EUR", "type": "credit"]],
            "categories": [["key": "food", "name": "Food"], ["key": "fees", "name": "Fees"]],
            "sources": [
                NativeAgentFixture.source(account: "old-card"),
                NativeAgentFixture.source("Cash 2024", account: unit.account.id.rawValue.uuidString),
            ],
        ]
        var id: NativeAgentJSON?
        for start in stride(from: 0, to: rows.count, by: 500) {
            var fields = id == nil ? declarations : ["importId": id ?? .null]
            fields["rows"] = .array(Array(rows[start..<min(start + 500, rows.count)]))
            let reply = try await NativeAgentFixture.stage(server, fields)
            id = try #require(reply.value?["importId"])
        }
        let text = try #require(id?.text)
        _ = try await NativeAgentFixture.submit(server, text)
        try await fixture.approve(text)
        let ledger = try await fixture.ledger()
        let card = try #require(ledger.accounts.first { $0.name == "Old card" })
        #expect(card.metadata.state == .archived)
        let cardUnit = try #require(ledger.units.first { $0.account.id == card.id })
        let opening = try #require(ledger.openings.first { $0.accountUnit.id == cardUnit.id })
        #expect(opening.amount == Money(.zero, currency: .eur))
        #expect(opening.date == (try FinancialDate(year: 2027, month: 1, day: 15)))
        let balance = try ledger.balance(for: cardUnit.reference, asOf: opening.date)
        #expect(balance.basis == .anchored(Money(.zero, currency: .eur)))
        #expect(ledger.events.filter { $0.movements.contains { $0.accountUnit.id == cardUnit.id } }.count == 3)
        #expect(ledger.events.count == 2_003)
        let cash = try ledger.balance(for: unit.reference, asOf: fixture.today)
        #expect(cash.basis == .anchored(try Money("500", currency: .eur)))
        #expect(ledger.catalog.categories.contains { $0.name == "Food" })
    }

    @Test func approvedRefundIsAnUnlinkedRefundInAnExpenseCategory() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let books: [String: NativeAgentJSON] = ["category": "books"]
        let reply = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "categories": [["key": "books", "name": "Books"]],
                    "sources": [NativeAgentFixture.source(account: cash)],
                    "rows": [
                        NativeAgentFixture.line("st-1", amount: "21.00", account: cash, extra: books),
                        NativeAgentFixture.line(
                            "st-2", date: "2024-03-20", amount: "21.00", account: cash,
                            extra: books.merging(["kind": "refund"]) { $1 }),
                    ],
                ]
            ).value)
        let id = try #require(reply["importId"]?.text)
        _ = try await NativeAgentFixture.submit(server, id)
        try await fixture.approve(id)
        let ledger = try await fixture.ledger()
        let category = try #require(ledger.catalog.categories.first { $0.name == "Books" })
        #expect(category.applicability == .expense)
        let refund = try #require(ledger.events.first { $0.components.first?.purpose == .refund })
        #expect(refund.components.count == 1)
        #expect(refund.movements.map(\.amount) == [try Money("21", currency: .eur)])
        #expect(refund.content.classifications.map { $0.category?.id } == [category.id])
        #expect(refund.content.annotations.refundLinks.isEmpty)
        #expect(ledger.events.filter { $0.components.first?.purpose == .expense }.count == 1)
        let start = try FinancialDate(year: 2024, month: 3, day: 1)
        let march = try ledger.grossActivity(in: .init(start: start, end: try start.adding(days: 30)))
        let total = try #require(march.totals.first)
        #expect(total.refunds == (try Money("21", currency: .eur)))
        #expect(total.income.amount.isZero)
        #expect(total.netSpending.amount.isZero)
    }

    @Test func rejectedImportLeavesTheBook() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let line = NativeAgentFixture.line("one", account: cash, extra: ["category": "food"])
        let reply = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "categories": [["key": "food", "name": "Food"], ["key": "fees", "name": "Fees"]],
                    "sources": [NativeAgentFixture.source(account: cash)], "rows": [line],
                ]
            ).value)
        let id = try #require(reply["importId"]?.text)
        _ = try await NativeAgentFixture.submit(server, id)
        let before = try await fixture.ledger()
        try await fixture.book.imports.reject(try #require(UUID(uuidString: id)), at: NativeAgentFixture.instant)
        let after = try await fixture.ledger()
        #expect(after.catalog.categories == before.catalog.categories)
        #expect(after.events == before.events)
        let listed = try #require(try await NativeAgentFixture.call(server, "proposals").value)
        #expect(listed["imports"]?.items?.first?["state"] == "rejected")
    }

    @Test func approvedCapitalValueIsImported() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let saved = try CapitalSnapshot(
            metadata: RecordMetadata(spaceID: fixture.space, createdAt: NativeAgentFixture.instant),
            date: FinancialDate(year: 2024, month: 11, day: 30), origin: .saved, currency: .eur, assets: nil,
            liabilities: nil, netWorth: Money("9000", currency: .eur), estimates: .exact)
        let read = try await fixture.repository.read(spaceID: fixture.space)
        _ = try await fixture.repository.commit(
            LedgerCommand(
                identity: CommandIdentity(payloadDigest: "saved"), operations: [.capitalSnapshot(saved)],
                authorDeviceID: UUID()),
            expectedBasis: read.basis, at: NativeAgentFixture.instant)
        let server = fixture.historian()
        let reply = try await
            (NativeAgentFixture.stage(
                server,
                [
                    "sources": [NativeAgentFixture.source(account: cash)],
                    "capital": [
                        ["date": "2024-12-31", "currency": "EUR", "netWorth": "12400.00"],
                        ["date": "2024-11-30", "currency": "EUR", "netWorth": "9100.00"],
                    ],
                ]
            ))
        #expect(reply.failure == nil, "\(String(describing: reply.failure))")
        let states = try #require(reply.value?["capital"]?.items)
        #expect(states.map { $0["state"] } == ["staged", "notStaged"])
        #expect(states[1]["reason"]?.text?.contains("saved") == true)
        let id = try #require(reply.value?["importId"]?.text)
        _ = try await NativeAgentFixture.submit(server, id)
        try await fixture.approve(id)
        let snapshots = try await fixture.ledger().capital.snapshots
        let imported = try #require(snapshots.first { $0.date == (try? FinancialDate(year: 2024, month: 12, day: 31)) })
        #expect(imported.origin == .imported)
        #expect(imported.netWorth == (try Money("12400", currency: .eur)))
        #expect(snapshots.first { $0.origin == .saved }?.netWorth == (try Money("9000", currency: .eur)))
    }
}

@Suite struct NativeHistoryApprovalGuardTests {
    @Test func approvalChangesNothingWhenOnePartFails() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let server = fixture.historian()
        let reply = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "sources": [NativeAgentFixture.source(account: cash)],
                    "rows": [NativeAgentFixture.line("one", account: cash)],
                    "capital": [["date": "2024-12-31", "currency": "EUR", "netWorth": "12400.00"]],
                ]
            ).value)
        let id = try #require(reply["importId"]?.text)
        _ = try await NativeAgentFixture.submit(server, id)
        let saved = try CapitalSnapshot(
            metadata: RecordMetadata(spaceID: fixture.space, createdAt: NativeAgentFixture.instant),
            date: FinancialDate(year: 2024, month: 12, day: 31), origin: .saved, currency: .eur, assets: nil,
            liabilities: nil, netWorth: Money("9000", currency: .eur), estimates: .exact)
        let read = try await fixture.repository.read(spaceID: fixture.space)
        _ = try await fixture.repository.commit(
            LedgerCommand(
                identity: CommandIdentity(payloadDigest: "saved"), operations: [.capitalSnapshot(saved)],
                authorDeviceID: UUID()),
            expectedBasis: read.basis, at: NativeAgentFixture.instant)
        await #expect(throws: (any Error).self) { try await fixture.approve(id) }
        #expect(try await fixture.ledger().events.isEmpty)
        let listed = try #require(try await NativeAgentFixture.call(server, "proposals").value)
        #expect(listed["imports"]?.items?.first?["state"] == "submitted")
    }
}

extension NativeAgentJSON {
    fileprivate var objectValue: [String: NativeAgentJSON] {
        if case .object(let fields) = self { fields } else { [:] }
    }
}

extension AccountUnit {
    fileprivate var reference: ScopedReference<AccountUnit> { .init(spaceID: metadata.spaceID, id: id) }
}
