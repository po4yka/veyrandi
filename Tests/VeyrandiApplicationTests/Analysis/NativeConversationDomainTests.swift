import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Names the budget limit of the input, so the answer shows the amount that the app calculated.
private actor BudgetModel: NativeAnalysisModel {
    private(set) var inputs: [NativeConversationInput] = []
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4_096, runtime: "Synthetic"))
    }
    func converse(_ input: NativeConversationInput) -> NativeAnalysisSelection {
        inputs.append(input)
        let limit = input.values.first { $0.kind == .budgetLimit }?.id ?? "v1"
        return .init(reply: .init(sentences: [.init(text: "The limit is {\(limit)}.", evidence: [limit])]))
    }
}

/// The Data scope domains: Records are always on; Budgets, Subscriptions and Planned payments join only when the
/// person turns them on, and each sent amount is a value that the app calculated.
struct NativeConversationDomainTests {
    private func budgetRead(_ fixture: SpendingFixture) throws -> FinancialEngineRead {
        let read = try fixture.read
        var input = NativeBudgetInput(
            spaceID: fixture.entry.space, anchor: try FinancialDate(year: 2026, month: 9, day: 1),
            horizonEnd: try FinancialDate(year: 2026, month: 9, day: 30))
        input.name = "Food"; input.currency = .eur; input.cycle = .months(1); input.rollover = .none
        let prepared = try NativeBudgetPreparation.prepare(
            input, amounts: .init(limit: Money("150.00", currency: .eur)), read: read,
            deviceID: fixture.entry.device, at: fixture.entry.instant)
        return try fixture.entry.read(read.ledger.applying(prepared.command, at: fixture.entry.instant).book)
    }

    private func service(
        _ read: FinancialEngineRead, model: some NativeAnalysisModel, history: SpendingHistory = SpendingHistory()
    ) -> NativeAnalysisService {
        NativeAnalysisService(repository: SpendingRepository(read), model: model, history: history)
    }

    @Test func budgetsStayOutUntilTheDomainIsOn() async throws {
        let fixture = try SpendingFixture()
        let prepared = try await service(budgetRead(fixture), model: BudgetModel()).prepare(fixture.request())
        #expect(prepared.request.domains.isEmpty)
        #expect(prepared.conversation.budgets.isEmpty)
        #expect(!prepared.conversationValues.contains { $0.kind == .budgetLimit })
        let prompt = try #require(String(data: prepared.conversationInput.prompt(), encoding: .utf8))
        #expect(!prompt.contains("Food"))
    }

    @Test func theBudgetsDomainSendsTheLimitAndTheSpendingAsValues() async throws {
        let fixture = try SpendingFixture()
        let scope = try NativeAccountAnalysisRequest.scope(spaceID: fixture.entry.space, domains: [.budgets])
        let model = BudgetModel()
        let analysis = service(try budgetRead(fixture), model: model)
        // The budget holds a USD record, so without a reviewed rate it is incomplete and stays out.
        let unrated = try await analysis.prepare(fixture.request(scope: scope))
        #expect(unrated.conversation.budgets.isEmpty)
        #expect(try unrated.validatedContext().omittedDomains == [.budgets])
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(
                source: "Manual", date: fixture.entry.day, observedAt: fixture.entry.instant, manualOverride: true))
        let prepared = try await analysis.prepare(
            fixture.request(scope: scope, spending: .init(currency: .eur, rates: [rate])))
        #expect(prepared.request.domains == [.budgets])
        let budget = try #require(prepared.conversation.budgets.first)
        #expect(budget.name == "Food")
        #expect(budget.limit == (try Money("150.00", currency: .eur)))
        // 80.00 EUR and 10.00 USD at 0.5 this month.
        #expect(budget.spent == (try Money("85.00", currency: .eur)))
        let limit = try #require(prepared.conversationValues.first { $0.kind == .budgetLimit })
        #expect(limit.name == "Food" && limit.money == budget.limit)
        #expect(prepared.conversationValues.contains { $0.kind == .budgetSpent && $0.money == budget.spent })
        let prompt = try #require(String(data: prepared.conversationInput.prompt(), encoding: .utf8))
        #expect(prompt.contains("\"budgets\"") && prompt.contains("Food"))
        #expect(prompt.contains("\"limit\":\"\(limit.id)\""), "A budget names its amounts by their value tokens.")
        #expect(try prepared.validatedContext().inputs.contains { $0.domains == [.budgets] })

        guard case .saved(let record, _) = try await analysis.perform(prepared) else {
            Issue.record("The answer did not save.")
            return
        }
        let sentence = try #require(record.answer?.sentences.first)
        #expect(sentence.parts.contains(.amount(budget.limit)))
    }

    @Test func aDomainChangeStartsANewThread() async throws {
        let fixture = try SpendingFixture()
        let history = SpendingHistory()
        let analysis = service(try budgetRead(fixture), model: BudgetModel(), history: history)
        let first = try await analysis.prepare(fixture.request())
        _ = try await analysis.perform(first)
        let scope = try NativeAccountAnalysisRequest.scope(spaceID: fixture.entry.space, domains: [.budgets])
        await #expect(throws: NativeAnalysisFailure.threadChanged) {
            try await analysis.prepare(
                fixture.request(scope: scope, thread: first.request.run.conversation.id))
        }
    }

    @Test func aScopeWithAnotherDomainIsRefused() async throws {
        let fixture = try SpendingFixture()
        let scope = try AnalysisScope(spaces: [fixture.entry.space], domains: [.accounts, .activity, .goals])
        await #expect(throws: NativeAnalysisFailure.invalidScope) {
            try await service(budgetRead(fixture), model: BudgetModel()).prepare(fixture.request(scope: scope))
        }
    }
}
