import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite struct NativeHistoryReviewTests {
    @Test func reviewShowsAttentionRowsFirstAndApprovesTheSourcesThePersonKeeps() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let content = try await Self.submit(fixture, cash: cash)
        var decision = NativeHistoryDecision(state: .submitted, resolvedAt: NativeAgentFixture.instant)
        let review = try NativeHistoryImportReview(content, decision: decision, book: try await fixture.ledger())
        #expect(review.rows.map(\.state) == [.possibleDuplicate, .included, .included, .included])
        #expect(review.rows.first?.source == "Phone")
        #expect(review.included == 3)
        let capital = try #require(review.capital.first)
        #expect(capital.date == (try FinancialDate(year: 2024, month: 12, day: 31)))
        #expect(capital.currency == .eur)
        #expect(capital.assets == (try Money("1000", currency: .eur)))
        #expect(capital.liabilities == (try Money("250", currency: .eur)))
        #expect(capital.netWorth == (try Money("750", currency: .eur)))
        let difference = try Money("17.50", currency: .eur)
        #expect(review.sources.map(\.balance) == [.difference(difference), .unavailable])
        #expect(review.sources.map(\.rows) == [2, 2])
        #expect(review.sources.map(\.id) == ["Bank 2024", "Phone"])
        #expect(review.first.map(NativePersonalAPIRecords.dateText) == "2024-03-10")
        #expect(review.last.map(NativePersonalAPIRecords.dateText) == "2024-05-01")
        let duplicate = try #require(review.rows.first)
        #expect(duplicate.match == "Bank 2024")
        var kept = decision
        kept.includedRows = [duplicate.id]
        let both = try NativeHistoryImportReview(content, decision: kept, book: try await fixture.ledger())
        #expect(both.rows.first?.id == duplicate.id)
        #expect(both.rows.first?.state == .included)
        #expect(both.included == 4)
        decision.excludedSources = ["Phone"]
        let part = try NativeHistoryImportReview(content, decision: decision, book: try await fixture.ledger())
        #expect(part.included == 2)
        #expect(part.sources.map(\.excluded) == [false, true])
        #expect(part.totals.map(\.category) == [nil, "Food"])
        #expect(part.totals.map(\.money) == [try Money("30.00", currency: .eur), try Money("12.50", currency: .eur)])
        try await fixture.book.imports.approve(
            content.header.id, decision: decision, repository: fixture.repository, device: NativeAgentFixture.device)
        try await fixture.book.imports.add(content.header.id, repository: fixture.repository)
        let events = try await fixture.ledger().events
        #expect(events.count == 2)
        #expect(events.allSatisfy { $0.origin?.imported?.sourceLabel == "Bank 2024" })
    }

    @Test func categoryCorrectedInTheReviewLeavesNoInferredMark() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let cash = try await fixture.setUp().unit.account.id.rawValue.uuidString
        let content = try await Self.submit(fixture, cash: cash)
        var decision = NativeHistoryDecision(state: .submitted, resolvedAt: NativeAgentFixture.instant)
        decision.excludedSources = ["Phone"]
        let before = try NativeHistoryImportReview(content, decision: decision, book: try await fixture.ledger())
        let grocer = try #require(before.rows.first { $0.payee == "Grocer" })
        #expect(grocer.category == "food")
        #expect(grocer.categoryInferred)
        #expect(before.categories.map(\.name).contains("Fees"))
        decision.categories[grocer.id] = "fees"
        let after = try NativeHistoryImportReview(content, decision: decision, book: try await fixture.ledger())
        let corrected = try #require(after.rows.first { $0.id == grocer.id })
        #expect(corrected.category == "fees")
        #expect(!corrected.categoryInferred)
        try await fixture.book.imports.approve(
            content.header.id, decision: decision, repository: fixture.repository, device: NativeAgentFixture.device)
        try await fixture.book.imports.add(content.header.id, repository: fixture.repository)
        let ledger = try await fixture.ledger()
        let record = try #require(ledger.events.first { $0.origin?.imported?.inferred.isEmpty == false })
        #expect(record.origin?.imported?.inferred == [.counterparty])
        let fees = try #require(ledger.catalog.categories.first { $0.name == "Fees" })
        #expect(record.content.classifications.compactMap { $0.category?.id } == [fees.id])
        let stored = try await fixture.book.imports.find(content.header.id)
        #expect(stored?.decision?.categories == [grocer.id: "fees"])
    }

    private static func submit(_ fixture: NativeAgentFixture, cash: String) async throws -> NativeHistoryContent {
        let server = fixture.historian()
        let reply = try #require(
            try await NativeAgentFixture.stage(
                server,
                [
                    "categories": [["key": "food", "name": "Food"], ["key": "fees", "name": "Fees"]],
                    "sources": [
                        NativeAgentFixture.source(
                            account: cash,
                            extra: ["currency": "EUR", "openingBalance": "100.00", "closingBalance": "40.00"]),
                        NativeAgentFixture.source("Phone", kind: "message", account: cash),
                    ],
                    "capital": [
                        [
                            "date": "2024-12-31", "currency": "EUR", "assets": "1000", "liabilities": "250",
                            "netWorth": "750",
                        ]
                    ],
                    "rows": [
                        NativeAgentFixture.line(
                            "st-1", account: cash,
                            extra: [
                                "payee": "Grocer", "category": "food", "inferred": ["category", "counterparty"],
                            ]),
                        NativeAgentFixture.line("st-2", date: "2024-04-02", amount: "30.00", account: cash),
                        NativeAgentFixture.line("sms-1", account: cash, source: "Phone"),
                        NativeAgentFixture.line(
                            "sms-2", date: "2024-05-01", amount: "7.00", account: cash, source: "Phone"),
                    ],
                ]
            ).value)
        let text = try #require(reply["importId"]?.text)
        _ = try await NativeAgentFixture.submit(server, text)
        let id = try #require(UUID(uuidString: text))
        return try #require(try await fixture.book.imports.find(id))
    }
}
