import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAgentReportToolsTests {
    private static let november = #"{"from":"2026-11-01","through":"2026-11-30","currency":"EUR"}"#

    @Test func aReportGivesTheTotalsOfThePeriodByCategoryAndAccount() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        try await fixture.expense("12.50", day: 2, unit: unit, category: category)
        try await fixture.expense("7.50", day: 9, unit: unit, category: category)
        try await fixture.expense("40", day: 10, note: "Fuel", unit: unit)
        try await fixture.expense("99", day: 31, month: 10, unit: unit, category: category)
        let server = fixture.server()
        let report = try #require(try await NativeAgentFixture.call(server, "report", Self.november).value)
        #expect(report["expenses"] == "60")
        #expect(report["income"] == "0")
        #expect(report["difference"] == "-60")
        #expect(report["reason"] == .null)
        #expect(report["currency"] == "EUR")
        let categories = try #require(report["categories"]?.items)
        let groceries = try #require(categories.first { $0["name"] == "Groceries" })
        #expect(groceries["expenses"] == "20")
        #expect(groceries["category"] == .string(category.id.rawValue.uuidString))
        #expect(categories.first { $0["category"] == .null }?["expenses"] == "40")
        let accounts = try #require(report["accounts"]?.items)
        #expect(accounts.count == 1)
        #expect(accounts.first?["name"] == "Cash")
        #expect(accounts.first?["expenses"] == "60")
        let schema = try #require(try await NativeAgentFixture.schemas(server)["report"])
        #expect(NativeAgentFixture.conforms(report, to: schema))
    }

    @Test func aReportFilteredByCategoryCountsOnlyThatCategory() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        try await fixture.expense("12.50", day: 2, unit: unit, category: category)
        try await fixture.expense("40", day: 10, unit: unit)
        let arguments =
            #"{"from":"2026-11-01","through":"2026-11-30","currency":"EUR","#
            + #""category":"\#(category.id.rawValue.uuidString)"}"#
        let report = try #require(try await NativeAgentFixture.call(fixture.server(), "report", arguments).value)
        #expect(report["expenses"] == "12.5")
    }

    @Test func aPeriodWithAnAbsentRateHoldsNoCombinedTotalAndStatesTheReason() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let dollars = try await fixture.addAccount("Travel card", currency: .usd)
        try await fixture.expense("10", day: 2, unit: unit)
        try await fixture.expense("25", day: 3, unit: dollars)
        let server = fixture.server()
        let report = try #require(try await NativeAgentFixture.call(server, "report", Self.november).value)
        #expect(report["expenses"] == .null)
        #expect(report["income"] == .null)
        #expect(report["difference"] == .null)
        #expect(report["reason"]?.text?.contains("no rate to EUR") == true)
        let accounts = try #require(report["accounts"]?.items)
        #expect(accounts.first { $0["name"] == "Cash" }?["expenses"] == "10")
        #expect(accounts.first { $0["name"] == "Travel card" }?["expenses"] == .null)
        let schema = try #require(try await NativeAgentFixture.schemas(server)["report"])
        #expect(NativeAgentFixture.conforms(report, to: schema))
    }

    @Test func invalidReportArgumentsNameTheirField() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let server = fixture.server()
        let cases = [
            (#"{"from":"2026-11-30","through":"2026-11-01","currency":"EUR"}"#, ["from", "through"]),
            (#"{"through":"2026-11-01","currency":"EUR"}"#, ["from", "through"]),
            (#"{"from":"2026-11-01","through":"2026-11-30"}"#, ["currency"]),
            (#"{"from":"2026-11-01","through":"2026-11-30","currency":"euros"}"#, ["currency"]),
            (#"{"from":"2026-11-01","through":"2026-11-30","currency":"EUR","account":"cash"}"#, ["account"]),
        ]
        for (arguments, fields) in cases {
            let failure = try #require(try await NativeAgentFixture.call(server, "report", arguments).failure)
            #expect(failure["code"] == "invalid")
            #expect(failure["items"] == .array(fields.map { .string($0) }))
        }
    }

    @Test func parseTextReadsAnEntryAndSavesNothing() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (_, _) = try await fixture.setUp()
        let server = fixture.server()
        let parsed = try #require(
            try await NativeAgentFixture.call(
                server, "parse_text", #"{"text":"coffee 4.50","locale":"en_US"}"#
            ).value)
        let item = try #require(parsed["items"]?.items?.first)
        #expect(item["amount"] == "4.5")
        #expect(item["name"] == "coffee")
        #expect(item["kind"] == "expense")
        let schema = try #require(try await NativeAgentFixture.schemas(server)["parse_text"])
        #expect(NativeAgentFixture.conforms(parsed, to: schema))
        let overview = try #require(try await NativeAgentFixture.call(server, "overview").value)
        #expect(overview["counts"]?["records"] == 0)
        for arguments in [#"{}"#, #"{"text":""}"#, #"{"text":"\#(String(repeating: "x", count: 601))"}"#] {
            let failure = try #require(try await NativeAgentFixture.call(server, "parse_text", arguments).failure)
            #expect(failure["items"] == ["text"])
        }
    }

    @Test func theReadLevelListsEveryReadTool() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let names = try await NativeAgentFixture.schemas(fixture.server(level: .read)).keys.sorted()
        #expect(names == ["capital", "get", "list", "overview", "parse_text", "plans", "report", "search_records"])
    }
}
