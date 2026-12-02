import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAgentWriteToolsTests {
    @Test func anAddedExpenseIsInTheBookWithItsGrantAndReason() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        let server = fixture.writer()
        let extra = #","category":"\#(category.id.rawValue.uuidString)","note":"Market""#
        let added = try #require(
            try await NativeAgentFixture.call(
                server, "add_records",
                NativeAgentFixture.add(NativeAgentFixture.row("12.50", account: unit, extra: extra))
            ).value)
        #expect(added["status"] == "committed")
        #expect(added["records"]?.items?.count == 1)
        let records = try await fixture.records(server)
        #expect(records.count == 1)
        #expect(records.first?["movements"]?.items?.first?["amount"] == "-12.5")
        #expect(records.first?["movements"]?.items?.first?["currency"] == "EUR")
        #expect(records.first?["note"] == "Market")
        #expect(records.first?["parts"]?.items?.first?["categories"]?.items?.first?["categoryName"] == "Groceries")
        let journal = try await fixture.repository.read(spaceID: fixture.space).ledger.journal
        #expect(journal.last?.command.reason == "Agent Laptop agent: Weekly market")
        let schema = try #require(try await NativeAgentFixture.schemas(server)["add_records"])
        #expect(NativeAgentFixture.conforms(added, to: schema))
    }

    @Test func invalidRowsNameTheirRowAndFieldAndAddNothing() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let dollars = try await fixture.addAccount("Travel card", currency: .usd)
        let server = fixture.writer()
        let transfer =
            #","toAccount":"\#(dollars.account.id.rawValue.uuidString)""#
        let cases: [(String, String)] = [
            (NativeAgentFixture.row("12,5O", account: unit), "amount"),
            (NativeAgentFixture.row("1.234", account: unit), "amount"),
            (NativeAgentFixture.row("-5", account: unit), "amount"),
            (NativeAgentFixture.row("5", account: unit, kind: "refund"), "kind"),
            (NativeAgentFixture.row("5", account: unit, extra: #","currency":"GBP""#), "currency"),
            (NativeAgentFixture.row("5", account: unit, kind: "transfer", extra: transfer), "received"),
            (#"{"kind":"expense","date":"2026-11-20","amount":"5","account":"\#(UUID().uuidString)"}"#, "account"),
            (#"{"kind":"expense","date":"20.11.2026","amount":"5","account":"x"}"#, "date"),
        ]
        for (bad, field) in cases {
            let rows = NativeAgentFixture.row("1", account: unit) + "," + bad
            let failure = try #require(
                try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(rows)).failure)
            #expect(failure["code"] == "invalid")
            #expect(failure["items"]?.items?.first?["row"] == 1)
            #expect(failure["items"]?.items?.first?["field"] == .string(field))
        }
        let currency = try #require(
            try await NativeAgentFixture.call(
                server, "add_records",
                NativeAgentFixture.add(NativeAgentFixture.row("5", account: unit, extra: #","currency":"GBP""#))
            ).failure)
        #expect(currency["items"]?.items?.first?["reason"]?.text?.contains("EUR") == true)
        #expect(try await fixture.records(server).isEmpty)
    }

    @Test func aTransferMovesMoneyBetweenTwoAccounts() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let dollars = try await fixture.addAccount("Travel card", currency: .usd)
        let server = fixture.writer()
        let extra = #","toAccount":"\#(dollars.account.id.rawValue.uuidString)","received":"54.20""#
        let result = try await NativeAgentFixture.call(
            server, "add_records",
            NativeAgentFixture.add(NativeAgentFixture.row("50", account: unit, kind: "transfer", extra: extra)))
        #expect(result.failure == nil)
        let added = try #require(result.value)
        let movements = try #require(added["records"]?.items?.first?["movements"]?.items)
        #expect(Set(movements.compactMap { $0["amount"]?.text }) == ["-50", "54.2"])
        #expect(Set(movements.compactMap { $0["currency"]?.text }) == ["EUR", "USD"])
    }

    @Test func aPreviewShowsTheResultAndChangesNothing() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer()
        let call = NativeAgentFixture.add(NativeAgentFixture.row("12.50", account: unit), extra: #","preview":true"#)
        let preview = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        #expect(preview["status"] == "preview")
        #expect(preview["records"]?.items?.count == 1)
        #expect(preview["balances"]?.items?.first?["balance"] == "487.5")
        let overview = try #require(try await NativeAgentFixture.call(server, "overview").value)
        #expect(overview["balances"]?.items?.first?["balance"] == "500")
        #expect(try await fixture.records(server).isEmpty)
        let bad = NativeAgentFixture.row("12,5O", account: unit)
        let plain = try #require(
            try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(bad)).failure)
        let previewed = try #require(
            try await NativeAgentFixture.call(
                server, "add_records", NativeAgentFixture.add(bad, extra: #","preview":true"#)
            ).failure)
        #expect(plain["code"] == previewed["code"])
        #expect(plain["items"] == previewed["items"])
    }

    @Test func aRepeatedWriteChangesNothingAndADifferentInputConflicts() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer()
        let operation = UUID()
        let call = NativeAgentFixture.add(NativeAgentFixture.row("12.50", account: unit), operation: operation)
        let first = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        let second = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        #expect(first["status"] == "committed")
        #expect(second["status"] == "replayed")
        #expect(second["records"]?.items?.first?["id"] == first["records"]?.items?.first?["id"])
        #expect(try await fixture.records(server).count == 1)
        let other = NativeAgentFixture.add(NativeAgentFixture.row("99", account: unit), operation: operation)
        let failure = try #require(try await NativeAgentFixture.call(server, "add_records", other).failure)
        #expect(failure["code"] == "conflict")
        #expect(failure["items"] == ["operationId"])
        #expect(try await fixture.records(server).count == 1)
        let noReason =
            #"{"operationId":"\#(UUID().uuidString)","records":[\#(NativeAgentFixture.row("1", account: unit))]}"#
        let missing = try #require(try await NativeAgentFixture.call(server, "add_records", noReason).failure)
        #expect(missing["items"] == ["reason"])
    }

    @Test func likelyDuplicatesStopAnAddUnlessARowAllowsIt() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer()
        let ten = (1...10).map { NativeAgentFixture.row("\($0)", day: $0, account: unit) }.joined(separator: ",")
        _ = try #require(try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(ten)).value)
        let again = try #require(
            try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(ten)).failure)
        #expect(again["code"] == "duplicate")
        #expect(again["items"]?.items?.count == 10)
        #expect(again["items"]?.items?.allSatisfy { $0["record"]?.text != nil } == true)
        #expect(try await fixture.records(server).count == 10)
        let allowed = NativeAgentFixture.row("1", day: 1, account: unit, extra: #","allowDuplicate":true"#)
        let separate = try #require(
            try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(allowed)).value)
        #expect(separate["status"] == "committed")
        let fresh = NativeAgentFixture.row("77", day: 15, account: unit)
        let pair = NativeAgentFixture.row("77", day: 15, account: unit, extra: #","allowDuplicate":true"#) + "," + fresh
        let second = try #require(
            try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(pair)).failure)
        #expect(second["code"] == "duplicate")
        #expect(second["items"]?.items?.count == 1)
        #expect(second["items"]?.items?.first?["row"] == 1)
        #expect(second["items"]?.items?.first?["sameAsRow"] == 0)
        #expect(try await fixture.records(server).count == 11)
    }

    @Test func aCategoryChangeNeedsTheCurrentRevisionOfEachRecord() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        let server = fixture.writer()
        let rows =
            NativeAgentFixture.row("10", day: 1, account: unit) + ","
            + NativeAgentFixture.row("20", day: 2, account: unit)
        _ = try #require(try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(rows)).value)
        let read = try await fixture.records(server)
        let set = #""set":{"category":"\#(category.id.rawValue.uuidString)"}"#
        func update(_ refs: String) -> String {
            #"{"operationId":"\#(UUID().uuidString)","reason":"Recategorize","records":[\#(refs)],\#(set)}"#
        }
        let later = NativeAgentFixture.row("5", day: 3, account: unit)
        _ = try #require(try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(later)).value)
        let changed = try #require(
            try await NativeAgentFixture.call(server, "update_records", update(NativeAgentFixture.refs(read))).value)
        #expect(changed["status"] == "committed")
        #expect(changed["records"]?.items?.count == 2)
        let names = try await fixture.records(server).map {
            $0["parts"]?.items?.first?["categories"]?.items?.first?["categoryName"]
        }
        #expect(names.filter { $0 == "Groceries" }.count == 2)
        let stale = try #require(
            try await NativeAgentFixture.call(server, "update_records", update(NativeAgentFixture.refs(read))).failure)
        #expect(stale["code"] == "conflict")
        #expect(stale["items"]?.items?.count == 2)
        #expect(stale["items"]?.items?.first?["revision"]?.whole != nil)
        let same = try #require(
            try await NativeAgentFixture.call(
                server, "update_records", update(NativeAgentFixture.refs(changed["records"]?.items ?? []))
            ).value)
        #expect(same["status"] == "unchanged")
    }

    @Test func aCategoryChangeOnASplitRecordFailsAndChangesNoRecordOfTheCall() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        let household = try await fixture.splitExpense(unit: unit, first: category)
        try await fixture.expense("3", day: 14, note: "Plain", unit: unit)
        let server = fixture.writer()
        let before = try await fixture.records(server)
        #expect(before.count == 2)
        let refs = NativeAgentFixture.refs(before)
        let call =
            #"{"operationId":"\#(UUID().uuidString)","reason":"Recategorize","records":[\#(refs)],"#
            + #""set":{"category":"\#(household.id.rawValue.uuidString)"}}"#
        let failure = try #require(try await NativeAgentFixture.call(server, "update_records", call).failure)
        #expect(failure["code"] == "invalid")
        #expect(failure["items"]?.items?.count == 1)
        #expect(failure["items"]?.items?.first?["reason"] == "split")
        let split = try #require(before.first { $0["note"] != "Plain" })
        #expect(failure["items"]?.items?.first?["record"] == split["id"])
        #expect(try await fixture.records(server) == before)
    }

    @Test func trashedRecordsLeaveTheSearchAndComeBackWithTheirValues() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        let server = fixture.writer()
        let extra = #","note":"Market""#
        let rows =
            NativeAgentFixture.row("10", day: 1, account: unit, extra: extra) + ","
            + NativeAgentFixture.row("20", day: 2, account: unit)
        _ = try #require(try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(rows)).value)
        let before = try await fixture.records(server)
        let refs = NativeAgentFixture.refs(before)
        let trash =
            #"{"operationId":"\#(UUID().uuidString)","reason":"Wrong import","records":[\#(refs)]}"#
        let trashed = try #require(try await NativeAgentFixture.call(server, "trash_records", trash).value)
        let group = try #require(trashed["trashGroup"]?.text)
        #expect(trashed["records"]?.items?.allSatisfy { $0["state"] == "trashed" } == true)
        #expect(try await fixture.records(server).isEmpty)
        let set = #""set":{"category":"\#(category.id.rawValue.uuidString)"}"#
        let update =
            #"{"operationId":"\#(UUID().uuidString)","reason":"Late","records":[\#(refs)],\#(set)}"#
        let gone = try #require(try await NativeAgentFixture.call(server, "update_records", update).failure)
        #expect(gone["code"] == "invalid")
        #expect(Set(gone["items"]?.items ?? []) == Set(before.compactMap { $0["id"] }))
        let listed = try #require(try await NativeAgentFixture.call(server, "list", #"{"kind":"trash"}"#).value)
        #expect(listed["items"]?.items?.first?["id"] == .string(group))
        let restore = #"{"operationId":"\#(UUID().uuidString)","reason":"Undo","trashGroup":"\#(group)"}"#
        let restored = try #require(try await NativeAgentFixture.call(server, "restore", restore).value)
        #expect(restored["status"] == "committed")
        let after = try await fixture.records(server)
        #expect(after.count == 2)
        #expect(Set(after.compactMap { $0["movements"]?.items?.first?["amount"]?.text }) == ["-10", "-20"])
        #expect(after.contains { $0["note"] == "Market" })
        let unknown = #"{"operationId":"\#(UUID().uuidString)","reason":"Undo","trashGroup":"\#(UUID().uuidString)"}"#
        let missing = try #require(try await NativeAgentFixture.call(server, "restore", unknown).failure)
        #expect(missing["items"] == ["trashGroup"])
    }

    @Test func aCallOverALimitFailsAndNamesTheLimit() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer()
        let tooMany = Array(repeating: NativeAgentFixture.row("1", account: unit), count: 501).joined(separator: ",")
        let size = try #require(
            try await NativeAgentFixture.call(server, "add_records", NativeAgentFixture.add(tooMany)).failure)
        #expect(size["code"] == "invalid")
        #expect(size["message"]?.text?.contains("500") == true)
        #expect(try await fixture.records(server).isEmpty)
        for index in 0..<60 {
            let call = NativeAgentFixture.add(
                NativeAgentFixture.row("\(index + 1)", day: 1 + index % 28, account: unit))
            _ = try #require(try await NativeAgentFixture.call(server, "add_records", call).value)
        }
        let next = NativeAgentFixture.add(NativeAgentFixture.row("999", account: unit))
        let rate = try #require(try await NativeAgentFixture.call(server, "add_records", next).failure)
        #expect(rate["code"] == "rate")
        #expect(rate["message"]?.text?.contains("60 writes") == true)
        #expect(rate["message"]?.text?.contains("Wait 60 seconds") == true)
        #expect(try await fixture.records(server).count == 60)
        let second = try fixture.grants.issue(
            name: "Laptop agent", scope: .readAndEdit, lifetime: .days(30), book: fixture.space.rawValue,
            at: NativeAgentFixture.instant)
        let book = NativeAgentBook(
            repository: fixture.repository, space: fixture.space, grant: second.grant.id, agent: "Laptop agent",
            device: NativeAgentFixture.device, proposals: fixture.proposals, today: { fixture.today },
            now: { NativeAgentFixture.instant })
        let other = fixture.server(tools: NativeAgentWriteTools.tools(book))
        #expect(try await NativeAgentFixture.call(other, "add_records", next).value?["status"] == "committed")
    }

    @Test func aReadGrantCannotWrite() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let server = fixture.writer(level: .read)
        #expect(try await NativeAgentFixture.schemas(server)["add_records"] == nil)
        let failure = try #require(
            try await NativeAgentFixture.call(
                server, "add_records", NativeAgentFixture.add(NativeAgentFixture.row("5", account: unit))
            ).failure)
        #expect(failure["code"] == "forbidden")
        #expect(try await fixture.records(server).isEmpty)
        #expect(try await fixture.proposals.all(at: NativeAgentFixture.instant).isEmpty)
    }
}
