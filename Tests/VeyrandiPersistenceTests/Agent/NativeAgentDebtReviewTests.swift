import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

struct NativeAgentDebtReviewTests {
    @Test func aFeeOnlyChangeShowsTheExactFeeAndCurrency() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: NativeAgentFixture.instant),
            definition: .init(name: "Loan", direction: .owed, principal: Money("100", currency: .eur)))
        let plan = try DebtPlan(debt: debt, opened: fixture.today, policy: .init(accrual: .interestFree))
        let seed = try LedgerCommand(
            identity: .init(payloadDigest: "loan"), operations: [.debt(plan)], authorDeviceID: NativeAgentFixture.device
        )
        let initial = try await fixture.repository.read(spaceID: fixture.space)
        _ = try await fixture.repository.commit(seed, expectedBasis: initial.basis, at: NativeAgentFixture.instant)
        let server = fixture.writer(level: .propose)
        let listed = try await NativeAgentFixture.call(server, "list", #"{"kind":"debts"}"#)
        guard case .object(var loan)? = listed.value?["items"]?.items?.first else {
            Issue.record("Expected the stored loan")
            return
        }
        let revision = try #require(loan["debt"]?["metadata"]?["revision"])
        loan["initialFees"] = ["amount": "7.25", "currency": "EUR"]
        let arguments: NativeAgentJSON = [
            "operationId": .string(UUID().uuidString), "reason": "Add a loan fee",
            "operations": [["kind": "debt", "value": .object(loan), "revision": revision]],
        ]
        let encoded = try #require(String(data: arguments.encoded(), encoding: .utf8))
        let result = try await NativeAgentFixture.call(server, "apply", encoded)
        #expect(result.value?["status"] == "proposed")
        let proposal = try #require(try await fixture.proposals.all(at: NativeAgentFixture.instant).first)
        let book = try await fixture.repository.read(spaceID: fixture.space).ledger
        let review = NativeAgentProposalReview.review(proposal, in: book, at: NativeAgentFixture.instant)
        guard case .entity("debts", "Loan", let fields) = try #require(review.changes.first).subject else {
            Issue.record("Expected the loan change")
            return
        }
        #expect(fields.contains { $0.path == "initialFees.amount" && $0.before == nil && $0.after == "7.25" })
        #expect(fields.contains { $0.path == "initialFees.currency" && $0.before == nil && $0.after == "EUR" })
    }
}
