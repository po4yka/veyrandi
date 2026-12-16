import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAgentCapitalToolsTests {
    private static let euros = #"{"currency":"EUR"}"#

    @Test func theCapitalHoldsThePositionsAndTheRemainderOfEachDebt() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        _ = try await fixture.setUp()
        _ = try await fixture.addAccount("Travel card", currency: .usd)
        try await addDebts(to: fixture)
        let server = fixture.server()

        let before = try #require(try await NativeAgentFixture.call(server, "capital", Self.euros).value)
        #expect(before["netWorth"] == .null)
        #expect(before["assetTotal"] == .null)
        #expect(before["liabilityTotal"] == .null)
        #expect(before["reason"] != .null)
        let card = try row("Travel card", of: before, "assets")
        #expect(card["amount"] == .null)
        #expect(card["reason"] == "The app has no rate to EUR for this position.")
        #expect(try row("Loan", of: before, "debts")["remaining"] == "110")

        _ = try await SwiftDataCurrencyStore(storeURL: fixture.ratesURL)
            .saveFeed(NativeAgentRatesTests().state(day: 26), expectedRevision: .initial)
        let capital = try #require(try await NativeAgentFixture.call(server, "capital", Self.euros).value)
        #expect(capital["today"] == "2026-11-27")
        #expect(capital["assetTotal"] == "620")
        #expect(capital["liabilityTotal"] == "88")
        #expect(capital["netWorth"] == "532")
        #expect(capital["estimated"]?["netWorth"] == true)
        #expect(capital["reason"] == .null)
        #expect(try row("Cash", of: capital, "assets")["estimated"] == false)
        #expect(try row("Travel card", of: capital, "assets")["amount"] == "80")
        #expect(try row("Loan", of: capital, "liabilities")["amount"] == "88")

        let loan = try row("Loan", of: capital, "debts")
        #expect(loan["direction"] == "owed")
        #expect(loan["currency"] == "USD")
        #expect(loan["remaining"] == "110")
        #expect(loan["principal"] == "100")
        #expect(loan["fees"] == "10")
        #expect(loan["interest"] == "0")
        #expect(try row("Friend", of: capital, "debts")["direction"] == "receivable")
        let later = try row("Later loan", of: capital, "debts")
        #expect(later["remaining"] == .null)
        #expect(later["reason"] == "The debt opens after today.")
        #expect(capital["liabilities"]?.items?.count == 1)
        let schema = try #require(try await NativeAgentFixture.schemas(server)["capital"])
        #expect(NativeAgentFixture.conforms(capital, to: schema))
        #expect(NativeAgentFixture.conforms(before, to: schema))
    }

    @Test func aHoldingWithNoPriceLeavesTheOtherValues() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        try await fixture.populateReadSections(unit: unit)
        let server = fixture.server(level: .read)
        let capital = try #require(try await NativeAgentFixture.call(server, "capital", Self.euros).value)
        #expect(capital["netWorth"] == .null)
        #expect(capital["assetTotal"] == .null)
        #expect(capital["liabilityTotal"] == "100")
        #expect(try row("Fund", of: capital, "assets")["reason"] == "The holding has no price that the app can use.")
        #expect(try row("Bicycle", of: capital, "assets")["amount"] == "100")
        let positions = try #require(capital["assets"]?.items) + #require(capital["liabilities"]?.items)
        #expect(Set(positions.compactMap { $0["kind"]?.text }) == ["units", "holdings", "noncash", "debts"])
        for position in positions {
            let kind = try #require(position["kind"]?.text)
            let id = try #require(position["id"]?.text)
            let found = try await NativeAgentFixture.call(server, "get", #"{"kind":"\#(kind)","id":"\#(id)"}"#)
            #expect(found.value?["item"] != nil, "\(kind)")
        }
        #expect(try await NativeAgentFixture.call(server, "capital", #"{"currency":"euro"}"#).value?["netWorth"] == nil)
    }

    @Test func twoPositionsWithOneIdentityStateTheConflict() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        let safe = try NoncashPosition(
            metadata: .init(spaceID: fixture.space, createdAt: NativeAgentFixture.instant),
            definition: .init(
                name: "Safe", direction: .asset, economicIdentity: "unit:\(unit.id.rawValue)"),
            valuations: [
                .init(
                    date: fixture.today, value: Money("80", currency: .eur), source: "Estimate",
                    recordedAt: NativeAgentFixture.instant)
            ])
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "safe"), operations: [.noncashPosition(safe)],
            authorDeviceID: NativeAgentFixture.device)
        let read = try await fixture.repository.read(spaceID: fixture.space)
        _ = try await fixture.repository.commit(command, expectedBasis: read.basis, at: NativeAgentFixture.instant)
        let capital = try #require(
            try await NativeAgentFixture.call(fixture.server(), "capital", Self.euros).value)
        #expect(capital["netWorth"] == .null)
        #expect(try row("Cash", of: capital, "assets")["amount"] == "500")
        #expect(
            try row("Safe", of: capital, "assets")["reason"]
                == "A different position has the same identity, and its value is absent or does not agree.")
    }

    private func row(_ name: String, of capital: NativeAgentJSON, _ field: String) throws -> NativeAgentJSON {
        try #require(capital[field]?.items?.first { $0["name"] == .string(name) })
    }

    private func addDebts(to fixture: NativeAgentFixture) async throws {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: NativeAgentFixture.instant)
        func plan(
            _ name: String, _ direction: DebtDirection, _ principal: Money, opened: FinancialDate, fee: Money? = nil
        ) throws -> LedgerCommandOperation {
            let debt = try Debt(
                metadata: metadata, definition: .init(name: name, direction: direction, principal: principal))
            return .debt(
                try DebtPlan(
                    debt: debt, opened: opened, policy: .init(accrual: .interestFree, initialFees: fee)))
        }
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "debts"),
            operations: [
                plan(
                    "Loan", .owed, Money("100", currency: .usd), opened: fixture.today,
                    fee: Money("10", currency: .usd)),
                plan("Friend", .receivable, Money("40", currency: .eur), opened: fixture.today),
                plan(
                    "Later loan", .owed, Money("70", currency: .eur),
                    opened: FinancialDate(year: 2026, month: 12, day: 1)),
            ], authorDeviceID: NativeAgentFixture.device)
        let read = try await fixture.repository.read(spaceID: fixture.space)
        _ = try await fixture.repository.commit(command, expectedBasis: read.basis, at: NativeAgentFixture.instant)
    }
}
