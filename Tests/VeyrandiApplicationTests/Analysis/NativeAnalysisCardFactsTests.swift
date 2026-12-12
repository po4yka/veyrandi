import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAnalysisCardFactsTests {
    @Test func workComparisonSendsOnlyTheReviewedCostAndHours() async throws {
        let fixture = try SpendingFixture()
        let window = try FinancialDateRange(start: fixture.entry.day.adding(days: -15), end: fixture.entry.day)
        let inputs = try NativeOverviewWorkInsight(
            cost: .price(name: "Private plan", amount: Money("125", currency: .eur)),
            earnings: .entered(netPay: Money("2000", currency: .eur), paidHours: ExactDecimal("100")),
            period: window)
        let resolved = try NativeWorkComparison.resolve(
            inputs, jobs: [], plans: [], book: fixture.book, read: fixture.read
        ).get()
        let result = try #require(try resolved.calculate(read: fixture.read, cutoff: fixture.entry.day))
        let work = try #require(NativeWorkAnalysis(resolved: resolved, result: result))
        let period = NativeSpendingRequest.Period.work(window, work)
        let scope = try NativeAccountAnalysisRequest.scope(spaceID: fixture.entry.space, period: period)
        let request = try fixture.request(
            units: [], scope: scope, spending: .init(period: period, currency: .eur),
            conversation: "How many hours?")
        let prepared = try await fixture.service().prepare(request)
        #expect(scope.domains == [.lifeTools])
        #expect(prepared.details.period == window)
        #expect(prepared.details.previous == nil)
        #expect(prepared.details.warnings.isEmpty)
        #expect(prepared.conversationValues.map(\.kind) == [.workCost])
        #expect(prepared.conversationValues.first?.money == (try Money("125", currency: .eur)))
        #expect(work.hours == (try ExactDecimal("6.25")))
        let prompt = try #require(String(data: prepared.conversationInput.prompt(), encoding: .utf8))
        #expect(prompt.contains(#""workHours":"6.25""#))
        #expect(prompt.contains(#""payBasis":"net""#))
        #expect(!prompt.contains("Private plan"))
        #expect(!prompt.contains("Groceries"))
        #expect(!prompt.contains("2000"))
        let checked = try prepared.answer(.init(sentences: [.init(text: "{workHours}", evidence: ["v1"])]))
        #expect(checked.sentences.first?.parts == [.workHours(work)])
        #expect(throws: NativeAnalysisFailure.unverifiedAmount) {
            try prepared.answer(.init(sentences: [.init(text: "99 hours", evidence: ["v1"])]))
        }
        await #expect(throws: NativeAnalysisFailure.invalidScope) {
            try await fixture.service().prepare(fixture.request(scope: scope, spending: request.spending))
        }
    }

    @Test func weeksUseHistoricalAccountsAndRoundTheTotalOnlyOnce() async throws {
        let fixture = try SpendingFixture()
        let entry = fixture.entry
        let end = try FinancialDate(year: 2026, month: 9, day: 13)
        var book = fixture.book
        for category in [fixture.groceries, fixture.taxi] {
            var draft = NativeEntryDraft(spaceID: entry.space, date: end)
            draft.source = .init(spaceID: entry.space, id: fixture.dollars.id)
            draft.category = .init(spaceID: entry.space, id: category.id)
            let expense = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money("0.01", currency: .usd)), read: entry.read(book),
                deviceID: entry.device, instant: entry.instant)
            book = try book.applying(expense.command, at: entry.instant).book
        }
        let later = entry.instant.addingTimeInterval(5)
        let archive = try NativeAccountManagement.archive(
            fixture.dollars.account.id, book: book, deviceID: entry.device, operationID: UUID(), at: later)
        book = try book.applying(archive, at: later).book
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.4"),
            provenance: .init(source: "Manual", date: entry.day, observedAt: entry.instant, manualOverride: true))
        let service = NativeAnalysisService(
            repository: SpendingRepository(try entry.read(book)), model: SpendingModel(), history: SpendingHistory(),
            now: Date.init)
        let period = NativeSpendingRequest.Period.weeks(ending: end, includesImported: true, category: nil)
        let request = try fixture.request(
            units: [fixture.dollars.id],
            scope: NativeAccountAnalysisRequest.scope(spaceID: entry.space, period: period),
            spending: .init(period: period, currency: .eur, rates: [rate]))
        let prepared = try await service.prepare(request)
        #expect(prepared.details.converted)
        #expect(try prepared.spending.current == Money("0.01", currency: .eur))
        #expect(try prepared.spending.previous == Money("4", currency: .eur))
        #expect(try prepared.spending.change == Money("-3.99", currency: .eur))
        #expect(prepared.conversationValues.last?.kind == .totalChange)
        #expect(prepared.conversationValues.last?.money == (try Money("-3.99", currency: .eur)))
        #expect(prepared.recordsRead == 3)
        let values = prepared.conversationValues
        let totals = values.filter { [.totalCurrent, .totalPrevious, .totalChange].contains($0.kind) }
        #expect(totals.map(\.estimated) == [true, true, true])
        #expect(values.filter { $0.name == "Groceries" }.map(\.estimated) == [true, false, true])
        #expect(values.filter { $0.name == "Taxi" }.map(\.estimated) == [true, true, true])
        let prompt = try #require(
            JSONSerialization.jsonObject(with: prepared.conversationInput.prompt()) as? [String: Any])
        let sent = try #require(prompt["values"] as? [[String: Any]])
        let marked = sent.filter { $0["approximate"] as? Bool == true }.compactMap { $0["id"] as? String }
        #expect(marked == values.filter(\.estimated).map(\.id))
        let delta = try #require(values.last)
        let answer = try prepared.answer(.init(sentences: [.init(text: "{\(delta.id)}", evidence: [delta.id])]))
        #expect(answer.sentences.first?.parts == [.amount(delta.money, estimated: true)])
        await #expect(throws: NativeAnalysisFailure.invalidScope) {
            try await service.prepare(fixture.request(units: [fixture.dollars.id]))
        }
    }
}
