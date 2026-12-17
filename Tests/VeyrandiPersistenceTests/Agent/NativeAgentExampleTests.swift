import Foundation
import Testing
import VeyrandiApplication
import VeyrandiMCP
import VeyrandiPersistence

struct NativeAgentExampleTests {
    @Test(arguments: [
        ["categories"], ["tags"], ["places"], ["counterparties"], ["rules"], ["templates"], ["debts"], ["noncash"],
        ["repeatingPayments"], ["budgets"], ["accounts", "units", "openings"], ["assets", "holdings"],
        ["targets", "goals"],
    ])
    func eachExampleIsACompleteOperationForApply(_ lists: [String]) async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let server = fixture.writer()
        var operations: [NativeAgentJSON] = []
        for list in lists {
            var example = try await Self.example(list, server)
            let previous = operations.last?["value"]
            switch list {
            case "units": example = try Self.replacing(example, "account", with: previous?["id"])
            case "openings": example = try Self.replacing(example, "unit", with: previous?["id"])
            case "holdings": example = try Self.replacing(example, "asset", with: previous?["id"])
            case "goals": example = try Self.replacing(example, "target", with: previous?["id"])
            default: break
            }
            operations.append(example)
        }
        let before = try await Self.count(lists, server)
        let reply = try await NativeAgentFixture.call(server, "apply", Self.request(operations))
        #expect(reply.value?["status"] == "committed", "\(lists): \(String(describing: reply.failure))")
        #expect(try await Self.count(lists, server) == before + lists.count)
    }

    @Test func anAgentRecordsTheFirstDebtFromTheExample() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let server = fixture.writer()
        let guess: NativeAgentJSON = ["kind": "debt", "value": ["name": "Alex", "principal": "30"]]
        let refused = try #require(try await NativeAgentFixture.call(server, "apply", Self.request([guess])).failure)
        let item = try #require(refused["items"]?.items?.first)
        #expect(item["field"] == "debt")
        #expect(item["reason"]?.text?.contains("Call list with the kind debts") == true)

        let listed = try #require(try await NativeAgentFixture.call(server, "list", #"{"kind":"debts"}"#).value)
        #expect(listed["items"] == [])
        #expect(listed["choices"]?["debt.direction"] == ["owed", "receivable"])
        var ids: Set<String> = []
        for name in ["Alex", "Sam"] {
            let example = try await Self.example("debts", server)
            guard case .object(var value)? = example["value"], case .object(var debt)? = value["debt"] else {
                Issue.record("Expected a debt")
                return
            }
            ids.insert(try #require(debt["id"]?.text))
            debt["name"] = .string(name)
            debt["principal"] = ["amount": "30", "currency": "EUR"]
            value["debt"] = .object(debt)
            let reply = try await NativeAgentFixture.call(
                server, "apply", Self.request([["kind": "debt", "value": .object(value)]]))
            #expect(reply.value?["status"] == "committed")
        }
        #expect(ids.count == 2)
        let capital = try #require(
            try await NativeAgentFixture.call(server, "capital", #"{"currency":"EUR"}"#).value)
        #expect(capital["liabilityTotal"] == "60")
    }

    @Test(arguments: [
        "accounts", "categories", "assets", "budgets", "counterparties", "debts", "holdings", "noncash",
        "repeatingPayments",
    ])
    func eachChoiceNamesAFieldOfTheExample(_ list: String) async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let reply = try #require(
            try await NativeAgentFixture.call(fixture.writer(level: .propose), "list", #"{"kind":"\#(list)"}"#).value)
        guard case .object(let choices)? = reply["choices"] else {
            Issue.record("No choices of \(list)")
            return
        }
        for (path, values) in choices {
            let field = path.split(separator: ".").reduce(reply["example"]?["value"]) { $0?[String($1)] }
            let value = try #require(field?.items?.first ?? field, "\(list) has no field \(path)")
            #expect(values.items?.contains(value) == true)
        }
    }

    @Test func aRepeatingPaymentHasNoExampleWithoutAnAccount() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let reply = try #require(
            try await NativeAgentFixture.call(fixture.writer(), "list", #"{"kind":"repeatingPayments"}"#).value)
        #expect(reply["items"] == [])
        #expect(reply["example"] == nil)
        #expect(reply["choices"] == nil)
    }

    @Test func aReadGrantGetsNoExample() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        let reply = try #require(
            try await NativeAgentFixture.call(fixture.writer(level: .read), "list", #"{"kind":"debts"}"#).value)
        #expect(reply["items"] == [])
        #expect(reply["example"] == nil)
        #expect(reply["choices"] == nil)
    }

    private static func example(_ list: String, _ server: NativeAgentServer) async throws -> NativeAgentJSON {
        let reply = try await NativeAgentFixture.call(server, "list", #"{"kind":"\#(list)"}"#)
        return try #require(reply.value?["example"], "No example of \(list)")
    }

    private static func replacing(
        _ operation: NativeAgentJSON, _ reference: String, with id: NativeAgentJSON?
    ) throws -> NativeAgentJSON {
        func change(_ json: NativeAgentJSON) -> NativeAgentJSON {
            guard case .object(var fields) = json else { return json }
            if case .object(var link)? = fields[reference], link["space"] != nil {
                link["id"] = id
                fields[reference] = .object(link)
                return .object(fields)
            }
            return .object(fields.mapValues(change))
        }
        let changed = change(operation)
        try #require(changed != operation, "No reference \(reference)")
        return changed
    }

    private static func count(_ lists: [String], _ server: NativeAgentServer) async throws -> Int {
        var count = 0
        for list in lists {
            let reply = try await NativeAgentFixture.call(server, "list", #"{"kind":"\#(list)"}"#)
            count += try #require(reply.value?["items"]?.items).count
        }
        return count
    }

    private static func request(_ operations: [NativeAgentJSON]) throws -> String {
        let arguments: NativeAgentJSON = [
            "operationId": .string(UUID().uuidString), "reason": "Add from the example",
            "operations": .array(operations),
        ]
        return try #require(String(data: arguments.encoded(), encoding: .utf8))
    }
}
