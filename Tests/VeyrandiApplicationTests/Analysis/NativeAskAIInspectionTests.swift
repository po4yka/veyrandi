import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private func savedRecord(
    _ fixture: SpendingFixture, spending: NativeSpendingRequest = .init(), question: String = "Why did I spend more?",
    thread: EntityID<AIConversation>? = nil
) async throws -> NativeAnalysisRecord {
    let service = try fixture.service()
    let prepared = try await service.prepare(
        try fixture.request(spending: spending, conversation: question, thread: thread))
    guard case .saved(let record, _) = try await service.perform(prepared) else {
        throw NativeAnalysisFailure.generationFailed
    }
    return record
}

private func cloud(_ prepared: NativeAnalysisPrepared, key: UUID) -> NativeAnalysisPrepared {
    .init(
        request: prepared.request, source: prepared.source, facts: prepared.facts, capturedAt: prepared.capturedAt,
        model: .init(
            modelID: "gpt-6.1-terra", contextSize: 128_000, runtime: "OpenAI API", provider: .openAI, keyHandle: key),
        spending: prepared.spending, conversation: prepared.conversation)
}

struct NativeAskAISuggestionTests {
    @Test("The month scope asks about the total and the category with the largest change")
    func monthScope() throws {
        let fixture = try SpendingFixture()
        let questions = NativeAskAISuggestions.compute(
            read: try fixture.read, units: [fixture.entry.sourceUnit.id], cutoff: fixture.entry.day,
            spending: .init())
        #expect(
            questions == [
                .spending, .rose(category: "Groceries", change: try Money("30.00", currency: .eur), estimated: false),
            ])
    }

    @Test("A scope without a comparison names its largest category instead")
    func noComparison() throws {
        let fixture = try SpendingFixture()
        let questions = NativeAskAISuggestions.compute(
            read: try fixture.read, units: [fixture.entry.sourceUnit.id], cutoff: fixture.entry.day,
            spending: .init(period: .days(20)))
        #expect(
            questions == [
                .spending,
                .largest(category: "Groceries", amount: try Money("70.00", currency: .eur), estimated: false),
            ])
    }

    @Test("A scope that cannot be calculated still offers the total question")
    func noFacts() throws {
        let fixture = try SpendingFixture()
        let questions = NativeAskAISuggestions.compute(
            read: try fixture.read, units: [fixture.entry.sourceUnit.id, fixture.dollars.id],
            cutoff: fixture.entry.day, spending: .init())
        #expect(questions == [.spending])
    }

    @Test("Only the subscription question turns on a Data scope domain")
    func subscriptionDomain() throws {
        #expect(NativeAskAISuggestion.subscriptions(try Money("9.99", currency: .eur)).domain == .subscriptions)
        #expect(NativeAskAISuggestion.spending.domain == nil)
    }
}

struct NativeAskAIInspectionTests {
    @Test("A checked answer names the records that the run read, and a scope without records has no footer")
    func provenance() async throws {
        let fixture = try SpendingFixture()
        let record = try await savedRecord(fixture)
        #expect(record.prepared.recordsRead == 4)
        #expect(record.provenance == .checked(records: 4))
        let empty = try await savedRecord(fixture, spending: .init(period: .days(1)))
        #expect(empty.prepared.recordsRead == 0)
        #expect(empty.provenance == nil)
    }

    @Test("Details hold the periods, the cutoff, the coverage, the warnings and the model")
    func details() async throws {
        let fixture = try SpendingFixture()
        let record = try await savedRecord(fixture)
        let details = record.prepared.details
        #expect(details.period == record.prepared.spending.window.current)
        #expect(details.previous == record.prepared.spending.window.previous)
        #expect(details.cutoff == fixture.entry.day)
        #expect(details.currency == .eur)
        #expect(details.recordsRead == 4)
        #expect(details.domains.isEmpty)
        #expect(details.warnings.isEmpty)
        #expect(details.modelID == NativeAnalysisModelInfo.onDeviceModelID && details.provider == nil)
        let empty = try await savedRecord(fixture, spending: .init(period: .days(1)))
        #expect(empty.prepared.details.warnings == [.noRecords])
    }

    @Test("Run detail names the question, accounts, turn, recipients and payer")
    func runDetail() async throws {
        let fixture = try SpendingFixture()
        let record = try await savedRecord(fixture, question: "Where did my money go?")
        let detail = record.inspection(thread: [record])
        #expect(detail.question == "Where did my money go?")
        #expect(detail.accounts == record.prepared.facts.map(\.accountName) && !detail.accounts.isEmpty)
        #expect(detail.turn == 1 && detail.turns == 1)
        #expect(detail.recipients.isEmpty && detail.payer == .nobody)
        let second = try await savedRecord(
            fixture, question: "And taxis?", thread: record.prepared.request.run.conversation.id)
        let remote = NativeAnalysisRecord(
            prepared: cloud(second.prepared, key: UUID()), state: .validated, selection: second.selection)
        let remoteDetail = remote.inspection(thread: [record, remote])
        #expect(remoteDetail.recipients == [.openAI] && remoteDetail.payer == .yourAccount(.openAI))
        #expect(remoteDetail.turn == 2 && remoteDetail.turns == 2)
    }

    @Test("An answer is stale when the records or the scope changed")
    func staleness() async throws {
        let fixture = try SpendingFixture()
        let record = try await savedRecord(fixture)
        let prepared = record.prepared
        let units = prepared.request.selectedUnits
        #expect(prepared.staleness(basis: prepared.source, units: units, period: .month, domains: []) == .current)
        #expect(
            prepared.staleness(basis: prepared.source, units: units, period: .days(7), domains: []) == .earlierScope)
        #expect(
            prepared.staleness(basis: prepared.source, units: units, period: .month, domains: [.budgets])
                == .earlierScope)
        #expect(
            prepared.staleness(basis: prepared.source, units: [fixture.dollars.id], period: .month, domains: [])
                == .earlierScope)
        let changed = try fixture.entry.read(
            fixture.book.applying(try fixture.expense(fixture.groceries, day: 11), at: fixture.entry.instant).book)
        #expect(prepared.staleness(basis: changed.basis) == .recordsChanged)
        #expect(prepared.staleness(basis: prepared.source) == .current)
    }
}

struct NativeAnalysisApprovalTests {
    @Test("The device route needs no approval and no review")
    func deviceRoute() async throws {
        let fixture = try SpendingFixture()
        let prepared = try await savedRecord(fixture).prepared
        #expect(NativeAnalysisApproval(prepared, pricing: nil) == nil)
        #expect(!NativeAnalysisApproval.needsReview(prepared, pricing: nil, reviewsBeforeSending: true, approval: nil))
    }

    @Test("With the review switch off, an approval covers the next question on the same route and scope")
    func reuse() async throws {
        let fixture = try SpendingFixture()
        let key = UUID()
        let first = cloud(try await savedRecord(fixture).prepared, key: key)
        let next = cloud(try await savedRecord(fixture, question: "And taxis?").prepared, key: key)
        let approval = try #require(NativeAnalysisApproval(first, pricing: nil))
        #expect(NativeAnalysisApproval.needsReview(next, pricing: nil, reviewsBeforeSending: true, approval: approval))
        #expect(NativeAnalysisApproval.needsReview(next, pricing: nil, reviewsBeforeSending: false, approval: nil))
        #expect(
            !NativeAnalysisApproval.needsReview(next, pricing: nil, reviewsBeforeSending: false, approval: approval))
    }

    @Test("A work comparison needs confirmation even if the book and previous approval still match")
    func confirmWorkSnapshot() async throws {
        let fixture = try SpendingFixture()
        let day = fixture.entry.day
        let work = try NativeWorkAnalysis(
            cost: Money("125", currency: .eur), hours: ExactDecimal("6.25"), pay: .net,
            converted: false, rounded: false)
        let period = try NativeSpendingRequest.Period.work(.init(start: day, end: day), work)
        let scope = try NativeAccountAnalysisRequest.scope(spaceID: fixture.entry.space, period: period)
        let request = try fixture.request(
            units: [], scope: scope, spending: .init(period: period, currency: .eur),
            conversation: "How many hours?")
        let prepared = try await fixture.service().prepare(request)
        #expect(NativeAnalysisApproval.needsReview(prepared, pricing: nil, reviewsBeforeSending: false, approval: nil))
        let remote = cloud(prepared, key: UUID())
        let approval = try #require(NativeAnalysisApproval(remote, pricing: nil))
        #expect(approval.covers(remote, pricing: nil))
        #expect(
            NativeAnalysisApproval.needsReview(remote, pricing: nil, reviewsBeforeSending: false, approval: approval))
    }

    @Test("A changed key, scope or price date opens the review again")
    func renewal() async throws {
        let fixture = try SpendingFixture()
        let key = UUID()
        let first = cloud(try await savedRecord(fixture).prepared, key: key)
        let approval = try #require(NativeAnalysisApproval(first, pricing: nil))
        let otherKey = cloud(first, key: UUID())
        #expect(!approval.covers(otherKey, pricing: nil))
        let otherPeriod = cloud(try await savedRecord(fixture, spending: .init(period: .days(7))).prepared, key: key)
        #expect(!approval.covers(otherPeriod, pricing: nil))
        let priced = try #require(NativeAIPricing(prompt: "0.000001", completion: "0.000002", listedAt: Date()))
        #expect(!approval.covers(first, pricing: priced))
        #expect(approval.covers(first, pricing: nil))
    }
}
