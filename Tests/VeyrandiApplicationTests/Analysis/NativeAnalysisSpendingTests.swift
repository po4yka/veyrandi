import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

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
        groceries = try VeyrandiCore.Category(metadata: metadata, name: "Groceries", color: .housing)
        taxi = try VeyrandiCore.Category(metadata: metadata, name: "Taxi", color: .housing)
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
        units: Set<EntityID<AccountUnit>>? = nil, scope override: AnalysisScope? = nil,
        spending: NativeSpendingRequest = .init(), conversation asked: String = "Why did I spend more?",
        thread: EntityID<AIConversation>? = nil, review: NativeAIReviewMark? = nil
    ) throws -> NativeAccountAnalysisRequest {
        let now = Date(), space = entry.space
        let metadata = try RecordMetadata(spaceID: space, createdAt: now)
        let scope = try override ?? NativeAccountAnalysisRequest.scope(spaceID: space)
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
            selectedUnits: units ?? [entry.sourceUnit.id], cutoff: entry.day,
            spending: spending, conversation: .init(question: asked), review: review)
    }

    func service(_ model: SpendingModel = SpendingModel()) throws -> NativeAnalysisService {
        NativeAnalysisService(
            repository: SpendingRepository(try read), model: model, history: SpendingHistory(), now: Date.init)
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

actor SpendingModel: NativeAnalysisModel {
    private(set) var inputs: [NativeConversationInput] = []
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4_096, runtime: "Synthetic"))
    }
    func converse(_ input: NativeConversationInput) -> NativeAnalysisSelection {
        inputs.append(input)
        return .init(reply: .init(sentences: [.init(text: "The first value is {v1}.", evidence: ["v1"])]))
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
    @Test func cardComparisonKeepsTwoClosedWeeksAccountsAndImportChoice() async throws {
        let fixture = try SpendingFixture()
        let entry = fixture.entry
        let end = try FinancialDate(year: 2026, month: 9, day: 13)
        let first = try FinancialDateRange(start: end.adding(days: -13), end: end.adding(days: -7))
        let second = try FinancialDateRange(start: end.adding(days: -6), end: end)
        var book = fixture.book
        for (day, unit, imported) in [
            (end, entry.sourceUnit, true), (end, entry.destinationUnit, false), (entry.day, entry.sourceUnit, false),
        ] {
            var draft = NativeEntryDraft(spaceID: entry.space, date: day)
            draft.source = .init(spaceID: entry.space, id: unit.id)
            draft.category = .init(spaceID: entry.space, id: fixture.taxi.id)
            if imported {
                draft.origin = try LedgerEventOrigin(
                    agent: "Test import",
                    imported: LedgerEventImport(
                        id: UUID(), sourceKind: .statement, sourceLabel: "Card", quote: nil, inferred: []))
            }
            let prepared = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: eur("21")), read: entry.read(book),
                deviceID: entry.device, instant: entry.instant)
            book = try book.applying(prepared.command, at: entry.instant).book
        }
        let model = SpendingModel()
        let service = NativeAnalysisService(
            repository: SpendingRepository(try entry.read(book)), model: model, history: SpendingHistory(),
            now: Date.init)
        for included in [true, false] {
            let period = NativeSpendingRequest.Period.weeks(ending: end, includesImported: included, category: nil)
            let request = try fixture.request(
                scope: NativeAccountAnalysisRequest.scope(spaceID: entry.space, period: period),
                spending: .init(period: period, currency: .eur))
            let prepared = try await service.prepare(request)
            #expect(
                prepared.request.run.request.scope.period
                    == (try FinancialDateRange(start: first.start, end: second.end)))
            #expect(prepared.spending.window.previous == first)
            #expect(prepared.spending.window.current == second)
            #expect(try prepared.spending.current == eur(included ? "91" : "70"))
            #expect(try prepared.spending.previous == eur("10"))
            #expect(prepared.conversation.records.isEmpty)
            #expect(prepared.conversation.accounts.isEmpty)
            #expect(!prepared.conversationValues.contains { $0.kind == .balance })
        }
        #expect(await model.inputs.isEmpty)
    }

    @Test func selectingTwoCurrenciesDoesNotIncludeTheOtherUnitOfAnAccount() async throws {
        let fixture = try SpendingFixture()
        let entry = fixture.entry
        let other = try AccountUnit(
            metadata: entry.source.metadata, account: entry.sourceUnit.account, currency: .usd)
        let opening = try AccountOpening(
            metadata: entry.source.metadata, unit: other, amount: Money("200", currency: .usd), date: entry.day)
        var book = try fixture.book.applying(
            entry.command("extra-unit", [.unit(other), .opening(opening)]), at: entry.instant
        ).book
        var draft = NativeEntryDraft(spaceID: entry.space, date: entry.day)
        draft.source = .init(spaceID: entry.space, id: other.id)
        draft.category = .init(spaceID: entry.space, id: fixture.taxi.id)
        let expense = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("99", currency: .usd)), read: entry.read(book),
            deviceID: entry.device, instant: entry.instant)
        book = try book.applying(expense.command, at: entry.instant).book
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Manual", date: entry.day, observedAt: entry.instant, manualOverride: true))
        let service = NativeAnalysisService(
            repository: SpendingRepository(try entry.read(book)), model: SpendingModel(), history: SpendingHistory(),
            now: Date.init)
        let request = try fixture.request(
            units: [entry.sourceUnit.id, fixture.dollars.id], spending: .init(currency: .eur, rates: [rate]))
        let prepared = try await service.prepare(request)
        #expect(try prepared.spending.current == eur("85"))
        #expect(!prepared.conversation.records.contains { $0.unit?.id == other.id })
    }

    @Test func workPeriodDoesNotAddAPreviousPeriodOrOtherAccount() async throws {
        let fixture = try SpendingFixture()
        let window = try FinancialDateRange(start: fixture.entry.day.adding(days: -15), end: fixture.entry.day)
        let period = NativeSpendingRequest.Period.work(window)
        let request = try fixture.request(
            scope: NativeAccountAnalysisRequest.scope(spaceID: fixture.entry.space, period: period),
            spending: .init(period: period, currency: .eur))
        let prepared = try await fixture.service().prepare(request)
        #expect(prepared.details.period == window)
        #expect(prepared.details.previous == nil)
        #expect(prepared.conversationValues.map(\.kind) == [.totalCurrent, .spendingCurrent])
        #expect(try prepared.spending.current == eur("70"))
    }

    @Test func subscriptionCardUsesOnlyTheTwelveMonthPlanAndChecksEveryAmount() async throws {
        let fixture = try SpendingFixture()
        let plans = try NativeSubscriptionPlanFixture(space: fixture.entry.space)
        let end = try plans.day(2027, 12, 31)
        let subscriptions = [
            try plans.steady("Music", .monthly(every: 1, day: 28), "9.99", through: end),
            try plans.steady("Storage", .monthly(every: 1, day: 3), "15", through: end, currency: .usd),
        ]
        let book = try LedgerBook(spaceID: plans.space, planning: .init(subscriptions: subscriptions))
        let projected = try plans.project(subscriptions)
        let period = NativeSpendingRequest.Period.subscriptionYear(projected.window)
        let scope = try NativeAccountAnalysisRequest.scope(
            spaceID: plans.space, domains: [.subscriptions], period: period)
        let request = try fixture.request(
            units: [], scope: scope, spending: .init(period: period, currency: .eur),
            conversation: "What will subscriptions cost?")
        let model = SpendingModel()
        let service = NativeAnalysisService(
            repository: SpendingRepository(try fixture.entry.read(book)), model: model, history: SpendingHistory(),
            now: Date.init)
        let prepared = try await service.prepare(request)
        #expect(await model.inputs.isEmpty)
        #expect(prepared.facts.isEmpty)
        #expect(prepared.spending.window.previous == nil)
        #expect(prepared.spending.window.current == projected.window)
        #expect(prepared.details.warnings.isEmpty)
        #expect(prepared.details.domains == [.subscriptions: 1])
        let forecast = try #require(prepared.spending.forecast)
        #expect(forecast.excluded == 1)
        #expect(forecast.total == (try eur("119.88")))
        #expect(forecast.months == projected.months.map(\.total))
        let input = prepared.conversationInput
        #expect(input.values.first?.kind == .subscriptionYear)
        #expect(input.values.first?.money == projected.total)
        #expect(input.values.dropFirst().map(\.name) == projected.months.map(\.id))
        let prompt = try #require(String(data: input.prompt(), encoding: .utf8))
        #expect(!prompt.contains("previousPeriod"))
        #expect(!prompt.contains("Music"))
        #expect(!prompt.contains("Storage"))
        #expect(throws: NativeAnalysisFailure.unverifiedAmount) {
            try prepared.answer(.init(sentences: [.init(text: "It is 999 EUR.", evidence: ["v1"])]))
        }
        _ = try await service.perform(prepared)
        #expect(await model.inputs == [input])
        await #expect(throws: NativeAnalysisFailure.invalidScope) {
            try await service.prepare(fixture.request(spending: request.spending))
        }
    }

    @Test func previousPeriodHasTheSameDaysAndClampsToTheMonthEnd() throws {
        let september = try NativeSpendingWindow(cutoff: FinancialDate(year: 2026, month: 9, day: 24))
        #expect(
            september.current
                == (try .init(start: .init(year: 2026, month: 9, day: 1), end: .init(year: 2026, month: 9, day: 24))))
        #expect(
            september.previous
                == (try FinancialDateRange(
                    start: .init(year: 2026, month: 8, day: 1), end: .init(year: 2026, month: 8, day: 24))))
        let march = try NativeSpendingWindow(cutoff: FinancialDate(year: 2026, month: 3, day: 31))
        #expect(march.previous?.end == (try FinancialDate(year: 2026, month: 2, day: 28)))
        let january = try NativeSpendingWindow(cutoff: FinancialDate(year: 2026, month: 1, day: 15))
        #expect(january.previous?.start == (try FinancialDate(year: 2025, month: 12, day: 1)))
    }

    @Test func factsAreExactAndRankedByTheSizeOfTheirChange() async throws {
        let fixture = try SpendingFixture()
        let prepared = try await fixture.service().prepare(fixture.request())
        let spending = prepared.spending
        #expect(spending.complete)
        #expect(try spending.current == eur("80.00"))
        #expect(try spending.previous == eur("70.00"))
        #expect(try spending.change == eur("10.00"))
        #expect(spending.categories.map(\.name) == ["Groceries", "Taxi"])
        let changes = try spending.categories.map { try $0.change }
        #expect(try changes == [eur("30.00"), eur("-20.00")])
        #expect(spending.categories.allSatisfy { $0.events.count == 2 })
    }

    @Test func dayBasedPeriodsCompareWithTheDaysJustBefore() throws {
        let cutoff = try FinancialDate(year: 2026, month: 9, day: 24)
        let week = try NativeSpendingWindow(.days(7), cutoff: cutoff)
        #expect(week.current.start == (try FinancialDate(year: 2026, month: 9, day: 18)))
        #expect(week.previous?.start == (try FinancialDate(year: 2026, month: 9, day: 11)))
        #expect(week.previous?.end == (try FinancialDate(year: 2026, month: 9, day: 17)))
        let since = try NativeSpendingWindow(.since(FinancialDate(year: 2026, month: 9, day: 1)), cutoff: cutoff)
        #expect(since.previous?.start == (try FinancialDate(year: 2026, month: 8, day: 8)))
        #expect(throws: NativeAnalysisFailure.invalidScope) {
            try NativeSpendingWindow(.days(400), cutoff: cutoff)
        }
    }

    @Test func aChosenPeriodChangesTheFacts() async throws {
        let fixture = try SpendingFixture()
        let request = try fixture.request(
            spending: .init(period: .since(FinancialDate(year: 2026, month: 9, day: 6))))
        let spending = try await fixture.service().prepare(request).spending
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
        let spending = try await fixture.service().prepare(request).spending
        #expect(spending.currency == .eur)
        #expect(spending.complete)
        #expect(try spending.current == eur("85.00"))
        #expect(spending.categories.first { $0.name == "Taxi" }?.current == (try eur("15.00")))
        let missing = try fixture.request(units: units, spending: .init(currency: .eur))
        let approximate = try await fixture.service().prepare(missing).spending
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
    }
}
