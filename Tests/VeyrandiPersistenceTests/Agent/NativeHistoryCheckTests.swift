import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite struct NativeHistoryCheckTests {
    @Test func checkReportsBalancesAndEmptyMonths() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let setUp = try await fixture.setUp()
        let cash = setUp.unit.account.id.rawValue.uuidString
        let groceries = setUp.category.id.rawValue.uuidString
        let server = fixture.historian()
        let months = [1, 2, 3, 4, 5, 6, 8, 9, 10, 11, 12]
        var rows = months.map { month in
            NativeAgentFixture.line(
                "st-\(month)", date: String(format: "2024-%02d-15", month), amount: month == 1 ? "15.00" : "4.00",
                account: cash, extra: ["category": .string(groceries)])
        }
        rows.append(NativeAgentFixture.line("sms-1", date: "2024-05-02", account: cash, source: "Phone"))
        let statement = NativeAgentFixture.source(
            account: cash,
            extra: [
                "currency": "EUR", "openingBalance": "100.00", "closingBalance": "40.00", "firstMonth": "2024-01",
                "lastMonth": "2024-12",
            ])
        let reply = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "sources": [statement, NativeAgentFixture.source("Phone", kind: "message", account: cash)],
                    "rows": .array(rows),
                ]
            ).value)
        let check = try await NativeAgentFixture.check(server, try #require(reply["importId"]?.text))
        let balances = try #require(check["balances"]?.items)
        let bank = try #require(balances.first { $0["source"] == "Bank 2024" })
        #expect(bank["available"] == true)
        #expect(bank["explained"] == false)
        #expect(bank["difference"]?["amount"] == "5")
        #expect(balances.first { $0["source"] == "Phone" }?["available"] == false)
        let empty = try #require(check["emptyMonths"]?.items?.first { $0["source"] == "Bank 2024" })
        #expect(empty["months"] == ["2024-07"])
        let totals = try #require(check["totals"]?.items)
        #expect(totals.contains { $0["category"] == "Groceries" && $0["total"]?["amount"] == "55" })
        #expect(check["months"]?.items?.count == 12)
        let schemas = try await NativeAgentFixture.schemas(server)
        #expect(NativeAgentFixture.conforms(check, to: try #require(schemas["history_check"])))
    }
}
