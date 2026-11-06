import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Synthetic spending: Groceries 40.00 EUR in August and 70.00 EUR in September, Taxi 30.00 EUR and 10.00 EUR.
struct Expense {
    let category: VeyrandiCore.Category
    let month: Int
    let day: Int
    let amount: String
}

struct SpendingFixture {
    let entry: NativeEntryFixture
    let groceries: VeyrandiCore.Category
    let taxi: VeyrandiCore.Category
    let dollars: AccountUnit
    let book: LedgerBook
    let owner: EntityID<LocalIdentity>

    init() throws {
        entry = try NativeEntryFixture()
        let metadata = entry.source.metadata
        groceries = try VeyrandiCore.Category(metadata: metadata, name: "Groceries")
        taxi = try VeyrandiCore.Category(metadata: metadata, name: "Taxi")
        let wallet = try Account(metadata: metadata, name: "Dollars", type: .cash)
        dollars = try AccountUnit(
            metadata: metadata, account: .init(spaceID: entry.space, id: wallet.id), currency: .usd)
        var book = try LedgerBook(spaceID: entry.space).applying(entry.setup(), at: entry.instant).book
        let opening = try AccountOpening(
            metadata: metadata, unit: dollars, amount: Money("100", currency: .usd),
            date: FinancialDate(year: 2026, month: 8, day: 1))
        book = try book.applying(
            entry.command(
                "spending-setup",
                [.category(groceries), .category(taxi), .account(wallet), .unit(dollars), .opening(opening)]),
            at: entry.instant
        ).book
        let expenses = [
            Expense(category: groceries, month: 8, day: 10, amount: "40.00"),
            Expense(category: groceries, month: 9, day: 10, amount: "70.00"),
            Expense(category: taxi, month: 8, day: 5, amount: "30.00"),
            Expense(category: taxi, month: 9, day: 5, amount: "10.00"),
        ]
        for expense in expenses {
            let (category, amount) = (expense.category, expense.amount)
            var draft = NativeEntryDraft(
                spaceID: entry.space, date: try FinancialDate(year: 2026, month: expense.month, day: expense.day))
            draft.source = .init(spaceID: entry.space, id: entry.sourceUnit.id)
            draft.category = .init(spaceID: entry.space, id: category.id)
            let prepared = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money(amount, currency: .eur)), read: entry.read(book),
                deviceID: entry.device, instant: entry.instant)
            book = try book.applying(prepared.command, at: entry.instant).book
        }
        // A USD taxi ride on the dollar account, used only when that account is selected.
        var ride = NativeEntryDraft(spaceID: entry.space, date: try FinancialDate(year: 2026, month: 9, day: 6))
        ride.source = .init(spaceID: entry.space, id: dollars.id)
        ride.category = .init(spaceID: entry.space, id: taxi.id)
        let prepared = try NativeEntryPreparation.prepare(
            ride, amounts: .init(amount: Money("10.00", currency: .usd)), read: entry.read(book),
            deviceID: entry.device, instant: entry.instant)
        book = try book.applying(prepared.command, at: entry.instant).book
        self.book = book
        owner = entry.principal
    }

    var read: FinancialEngineRead { get throws { try entry.read(book) } }

    func request(
        units: Set<EntityID<AccountUnit>>? = nil, question: NativeAnalysisQuestion = .spending,
        scope override: AnalysisScope? = nil, spending: NativeSpendingRequest? = nil,
        conversation asked: String? = nil, thread: EntityID<AIConversation>? = nil
    ) throws -> NativeAccountAnalysisRequest {
        let now = Date(), space = entry.space
        let metadata = try RecordMetadata(spaceID: space, createdAt: now)
        let scope = try override ?? question.scope(spaceID: space, cutoff: entry.day)
        let consent = ConsentScope(
            owner: owner,
            terms: try .init(
                scope: scope, recipients: [], funding: .application,
                validity: GrantValidity(issuedAt: now.addingTimeInterval(-60), expiresAt: now.addingTimeInterval(600))))
        let provider = try ProviderProfile(
            serviceID: NativeAnalysisModelInfo.onDeviceServiceID, label: "On device", route: .local)
        let profile = try AIProfile(
            provider: provider.id, modelID: NativeAnalysisModelInfo.onDeviceModelID, funding: .application)
        let conversation = AIConversation(
            id: thread ?? .init(), metadata: metadata, profile: profile.id, consent: consent.id)
        let run = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: space, id: conversation.id),
            request: .init(scope: scope, recipients: [], funding: .application))
        return .init(
            run: run,
            authorization: .init(consent: consent, conversation: conversation, profile: profile, provider: provider),
            selectedUnits: units ?? [entry.sourceUnit.id], cutoff: entry.day, question: question,
            spending: spending, conversation: asked.map { .init(question: $0) })
    }

    func service(_ model: SpendingModel = SpendingModel()) throws -> NativeAnalysisService {
        NativeAnalysisService(repository: SpendingRepository(try read), model: model, history: SpendingHistory())
    }
}

actor SpendingRepository: LedgerRepository {
    let value: FinancialEngineRead
    init(_ value: FinancialEngineRead) { self.value = value }
    func read(spaceID: SpaceID) -> FinancialEngineRead { value }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        throw DomainValidationError.invalidState("read-only test repository")
    }
}

/// Selects every increase into drivers and every decrease into offsets, or a fixed answer.
actor SpendingModel: NativeAnalysisModel {
    private(set) var inputs: [NativeAnalysisModelInput] = []
    let swapped: Bool
    let empty: Bool
    init(swapped: Bool = false, empty: Bool = false) { self.swapped = swapped; self.empty = empty }
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4_096, runtime: "Synthetic"))
    }
    func generate(_ input: NativeAnalysisModelInput) -> NativeAnalysisSelection {
        inputs.append(input)
        if empty { return .init(blocks: []) }
        let rising = input.facts.filter { $0.kind == .increase }.map(\.id)
        let falling = input.facts.filter { $0.kind == .decrease }.map(\.id)
        return .init(blocks: [
            .init(section: .drivers, factIDs: swapped ? falling : rising),
            .init(section: .offsets, factIDs: swapped ? rising : falling),
        ])
    }
}

actor SpendingHistory: NativeAnalysisHistoryStore {
    private var saved: [NativeAnalysisRecord] = []
    func records(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID) -> [NativeAnalysisRecord] {
        saved
    }
    func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) throws -> NativeAnalysisRecord {
        saved.removeAll { $0.prepared.request.run.id == record.prepared.request.run.id }
        saved.append(record)
        return record
    }
}

private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }

struct NativeAnalysisSpendingTests {
    @Test func previousPeriodHasTheSameDaysAndClampsToTheMonthEnd() throws {
        let september = try NativeSpendingWindow(cutoff: FinancialDate(year: 2026, month: 9, day: 24))
        #expect(
            september.current
                == (try .init(start: .init(year: 2026, month: 9, day: 1), end: .init(year: 2026, month: 9, day: 24))))
        #expect(
            september.previous
                == (try .init(start: .init(year: 2026, month: 8, day: 1), end: .init(year: 2026, month: 8, day: 24))))
        let march = try NativeSpendingWindow(cutoff: FinancialDate(year: 2026, month: 3, day: 31))
        #expect(march.previous.end == (try FinancialDate(year: 2026, month: 2, day: 28)))
        let january = try NativeSpendingWindow(cutoff: FinancialDate(year: 2026, month: 1, day: 15))
        #expect(january.previous.start == (try FinancialDate(year: 2025, month: 12, day: 1)))
    }

    @Test func factsAreExactAndRankedByTheSizeOfTheirChange() async throws {
        let fixture = try SpendingFixture()
        let prepared = try await fixture.service().prepare(fixture.request())
        let spending = try #require(prepared.spending)
        #expect(spending.complete)
        #expect(try spending.current == eur("80.00"))
        #expect(try spending.previous == eur("70.00"))
        #expect(try spending.change == eur("10.00"))
        #expect(spending.categories.map(\.name) == ["Groceries", "Taxi"])
        let changes = try spending.categories.map { try $0.change }
        #expect(try changes == [eur("30.00"), eur("-20.00")])
        #expect(spending.categories.map(\.kind) == [.increase, .decrease])
        #expect(spending.categories.allSatisfy { $0.events.count == 2 })
    }

    @Test func theModelGetsIdentifiersKindsAndRanksOnly() async throws {
        let fixture = try SpendingFixture()
        let prepared = try await fixture.service().prepare(fixture.request())
        let input = prepared.modelInput
        #expect(input.question == .spending)
        #expect(input.facts.map(\.kind) == [.increase, .decrease])
        #expect(input.facts.map(\.rank) == [1, 2])
        #expect(input.facts.map(\.id) == prepared.spending?.categories.map(\.id))
    }

    @Test func aValidSelectionIsSavedAndAWrongSectionFails() async throws {
        let fixture = try SpendingFixture()
        let delivered = try await fixture.service().perform(try await fixture.service().prepare(fixture.request()))
        guard case .saved(let record, _) = delivered else { Issue.record("not saved: \(delivered)"); return }
        #expect(record.state == .validated)
        #expect(record.selection?.blocks.map(\.section) == [.drivers, .offsets])

        let swapped = try fixture.service(SpendingModel(swapped: true))
        let outcome = try await swapped.perform(try await swapped.prepare(fixture.request()))
        guard case .saved(let failed, _) = outcome else { Issue.record("not saved: \(outcome)"); return }
        #expect(failed.failure == .invalidOutput)
        #expect(failed.selection == nil)
    }

    @Test func anEmptyAnswerFailsWhenCategoriesChanged() async throws {
        let fixture = try SpendingFixture()
        let service = try fixture.service(SpendingModel(empty: true))
        let outcome = try await service.perform(try await service.prepare(fixture.request()))
        guard case .saved(let record, _) = outcome else { Issue.record("not saved: \(outcome)"); return }
        #expect(record.failure == .invalidOutput)
    }

    @Test func dayBasedPeriodsCompareWithTheDaysJustBefore() throws {
        let cutoff = try FinancialDate(year: 2026, month: 9, day: 24)
        let week = try NativeSpendingWindow(.days(7), cutoff: cutoff)
        #expect(week.current.start == (try FinancialDate(year: 2026, month: 9, day: 18)))
        #expect(week.previous.start == (try FinancialDate(year: 2026, month: 9, day: 11)))
        #expect(week.previous.end == (try FinancialDate(year: 2026, month: 9, day: 17)))
        let since = try NativeSpendingWindow(.since(FinancialDate(year: 2026, month: 9, day: 1)), cutoff: cutoff)
        #expect(since.previous.start == (try FinancialDate(year: 2026, month: 8, day: 8)))
        #expect(throws: NativeAnalysisFailure.invalidScope) {
            try NativeSpendingWindow(.days(400), cutoff: cutoff)
        }
    }

    @Test func aChosenPeriodChangesTheFacts() async throws {
        let fixture = try SpendingFixture()
        // 6 to 24 September has only the September groceries; 18 August to 5 September has the taxi of 5 September.
        let request = try fixture.request(
            spending: .init(period: .since(FinancialDate(year: 2026, month: 9, day: 6))))
        let spending = try #require(try await fixture.service().prepare(request).spending)
        #expect(try spending.current == eur("70.00"))
        #expect(try spending.previous == eur("10.00"))
    }

    @Test func severalCurrenciesConvertAtTheReviewedRates() async throws {
        let fixture = try SpendingFixture()
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(
                source: "Manual", date: fixture.entry.day, observedAt: fixture.entry.instant, manualOverride: true))
        let units: Set<EntityID<AccountUnit>> = [fixture.entry.sourceUnit.id, fixture.dollars.id]
        let request = try fixture.request(units: units, spending: .init(currency: .eur, rates: [rate]))
        let spending = try #require(try await fixture.service().prepare(request).spending)
        #expect(spending.currency == .eur)
        #expect(spending.complete)
        // 10.00 USD at 0.5 is 5.00 EUR, so taxi is 15.00 EUR this month and spending is 85.00 EUR.
        #expect(try spending.current == eur("85.00"))
        #expect(spending.categories.first { $0.name == "Taxi" }?.current == (try eur("15.00")))
        let missing = try fixture.request(units: units, spending: .init(currency: .eur))
        let approximate = try #require(try await fixture.service().prepare(missing).spending)
        #expect(!approximate.complete)
    }

    @Test func accountsInSeveralCurrenciesAreRefusedBeforeAnythingRuns() async throws {
        let fixture = try SpendingFixture()
        let model = SpendingModel()
        await #expect(throws: NativeAnalysisFailure.mixedCurrencies) {
            try await fixture.service(model).prepare(
                fixture.request(units: [fixture.entry.sourceUnit.id, fixture.dollars.id]))
        }
        #expect(await model.inputs.isEmpty)
    }

    @Test func theSpendingQuestionNeedsTheActivityScopeOfBothPeriods() async throws {
        let fixture = try SpendingFixture()
        let accountsOnly = try AnalysisScope(spaces: [fixture.entry.space], domains: [.accounts])
        await #expect(throws: NativeAnalysisFailure.invalidScope) {
            try await fixture.service().prepare(fixture.request(scope: accountsOnly))
        }
        let overview = try NativeAnalysisQuestion.overview.scope(
            spaceID: fixture.entry.space, cutoff: fixture.entry.day)
        #expect(overview.domains == [.accounts] && overview.period == nil)
    }
}
