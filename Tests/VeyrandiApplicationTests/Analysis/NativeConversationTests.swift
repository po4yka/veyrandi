import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Replies with a fixed sentence and change list, and keeps each prompt that it received.
private actor ConversationModel: NativeAnalysisModel {
    private(set) var prompts: [String] = []
    private let reply: @Sendable (NativeAnalysisPrepared?) -> NativeConversationReply
    private let onCall: (@Sendable () async -> Void)?
    var prepared: NativeAnalysisPrepared?
    init(
        onCall: (@Sendable () async -> Void)? = nil,
        reply: @escaping @Sendable (NativeAnalysisPrepared?) -> NativeConversationReply
    ) {
        self.reply = reply; self.onCall = onCall
    }
    func set(_ value: NativeAnalysisPrepared) { prepared = value }
    /// The usage that the synthetic provider reports with each reply.
    private var usage: NativeAIUsage?
    func report(_ value: NativeAIUsage) { usage = value }
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4_096, runtime: "Synthetic"))
    }
    func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection {
        prompts.append(String(bytes: try input.prompt(), encoding: .utf8) ?? "")
        await onCall?()
        return .init(reply: reply(prepared), usage: usage)
    }
}

/// Counts every command, so a test can prove that generation does not write.
private actor ConversationRepository: LedgerRepository {
    var value: FinancialEngineRead
    private(set) var commits = 0
    init(_ value: FinancialEngineRead) { self.value = value }
    func read(spaceID: SpaceID) -> FinancialEngineRead { value }
    func replace(_ value: FinancialEngineRead) { self.value = value }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        commits += 1
        throw DomainValidationError.invalidState("no write in generation")
    }
}

private struct ConversationHarness {
    let fixture: SpendingFixture
    let model: ConversationModel
    let repository: ConversationRepository
    let history = SpendingHistory()
    let service: NativeAnalysisService

    let book: LedgerBook

    init(
        onCall: (@Sendable (ConversationRepository, FinancialEngineRead) async -> Void)? = nil,
        book extend: (SpendingFixture) throws -> LedgerBook = { $0.book },
        reply: @escaping @Sendable (NativeAnalysisPrepared?) -> NativeConversationReply
    ) throws {
        fixture = try SpendingFixture()
        book = try extend(fixture)
        let repository = ConversationRepository(try fixture.entry.read(book))
        self.repository = repository
        let changed = try fixture.entry.read(
            fixture.book.applying(try fixture.expense(fixture.groceries, day: 11), at: fixture.entry.instant).book)
        let wrapped: (@Sendable () async -> Void)? = onCall.map { call in
            { @Sendable in await call(repository, changed) }
        }
        model = ConversationModel(onCall: wrapped, reply: reply)
        service = NativeAnalysisService(repository: repository, model: model, history: history)
    }

    func ask(
        _ question: String = "Why did I spend more?", thread: EntityID<AIConversation>? = nil,
        units: Set<EntityID<AccountUnit>>? = nil
    ) async throws -> NativeAnalysisRecord {
        let prepared = try await service.prepare(
            try fixture.request(units: units, conversation: question, thread: thread))
        await model.set(prepared)
        guard case .saved(let record, _) = try await service.perform(prepared) else {
            throw NativeAnalysisFailure.generationFailed
        }
        return record
    }
}

extension SpendingFixture {
    /// One more expense in the current period, so the source and the values change.
    func expense(_ category: VeyrandiCore.Category, day: Int) throws -> LedgerCommand {
        var draft = NativeEntryDraft(spaceID: entry.space, date: try FinancialDate(year: 2026, month: 9, day: day))
        draft.source = .init(spaceID: entry.space, id: entry.sourceUnit.id)
        draft.category = .init(spaceID: entry.space, id: category.id)
        return try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("5.00", currency: .eur)), read: read,
            deviceID: entry.device, instant: entry.instant
        ).command
    }
}

private func valueID(_ prepared: NativeAnalysisPrepared?, name: String) -> String {
    prepared?.conversationValues.first { $0.name == name && $0.kind == .spendingCurrent }?.id ?? "missing"
}

struct NativeConversationTests {
    @Test func checkedTokenShowsTheLedgerAmountAndItsEvidence() async throws {
        let harness = try ConversationHarness { prepared in
            let id = valueID(prepared, name: "Groceries")
            return .init(sentences: [.init(text: "Groceries rose to {\(id)}.", evidence: [id])])
        }
        let record = try await harness.ask()
        #expect(record.state == .validated)
        let sentence = try #require(record.answer?.sentences.first)
        #expect(
            sentence.parts == [
                .text("Groceries rose to "), .amount(try Money("70.00", currency: .eur)), .text("."),
            ])
        #expect(sentence.evidence.count == 1)
        let prompt = try #require(await harness.model.prompts.first)
        #expect(prompt.contains("Why did I spend more?"))
        #expect(prompt.contains("Groceries"))
        #expect(prompt.contains("70"))
    }

    @Test func aWithheldReplyKeepsTheUsageThatTheProviderReported() async throws {
        let usage = NativeAIUsage(inputTokens: 120, outputTokens: 40, reportedCostUSD: "0.0042")
        // A reply with an amount that the app did not calculate is refused after it arrived.
        let refused = try ConversationHarness { _ in
            .init(sentences: [.init(text: "You spent 50 on food.", evidence: [])])
        }
        await refused.model.report(usage)
        let hidden = try await refused.ask()
        #expect(hidden.state == .refused)
        #expect(hidden.selection == nil)
        #expect(hidden.withheldUsage == usage)
        // Records that change while the model answers make the reply stale.
        let stale = try ConversationHarness(
            onCall: { repository, changed in await repository.replace(changed) },
            reply: { _ in .init(sentences: [.init(text: "Nothing stands out.", evidence: [])]) })
        await stale.model.report(usage)
        let late = try await stale.ask()
        #expect(late.failure == .staleReview)
        #expect(late.usage?.chargeUSD == Decimal(string: "0.0042"))
    }

    @Test(arguments: [
        "You spent 70.00 on groceries.", "You spent €70 on groceries.", "You spent seventy EUR on groceries.",
        "Вы потратили ٧٠ на еду.", "Вы потратили тысячу рублей.", "It was two hundred dollars.",
        "Это пять млн руб.", "Осталось полмиллиона.", "It was five hundred thousand.", "It costs 100 yen.",
        "Paid in eur.", "Paid in GBP.", "It was half-million.",
        "Groceries rose to {v999}.",
        "You spent about fifty on food.", "It took three days.", "Потрачено около пятидесяти.", "Это заняло три дня.",
        "You spent 50 on food.", "You spent 500 monthly.", "It rose by 20%.", "About 1,000 days.", "It was 0.5 days.",
        "Потрачено 50 за 3 дня.", "It was v3 days.",
        "There was a 1200 charge.", "Spending of 1500 may exceed it.", "Ушло 1500 разными покупками.",
        "Оплачено 1500 платежом.", "It took 3 day.",
        // An amount before a count noun: the context holds no such count.
        "There were 1200 charges.", "Было 1500 покупок.", "It took 900 days.", "Rose in 9 of 5 categories.",
        // A year outside the dates of the context, and a day that no month has.
        "It rose in 1999.", "It rose on November 45.", "There were 2026 charges.",
        // A year or a day after "of" does not make the first number a part, and a year needs its lead word.
        "You spent 1500 of 2026 on rent.", "You spent 20 of 31 October.", "You spent 2026 on food.",
        "There was a 2026 charge.",
    ])
    func unvalidatedAmountIsRefusedWithNoSentence(text: String) async throws {
        let harness = try ConversationHarness { _ in .init(sentences: [.init(text: text, evidence: [])]) }
        let record = try await harness.ask()
        #expect(record.state == .refused)
        #expect(record.failure == .unverifiedAmount)
        #expect(record.selection == nil)
        #expect(record.answer == nil)
    }

    @Test func ordinaryWordsPass() async throws {
        let harness = try ConversationHarness { _ in
            .init(sentences: [
                .init(text: "You should try to spend less on all recent centres in Europe.", evidence: [])
            ])
        }
        #expect(try await harness.ask().state == .validated)
    }

    @Test(arguments: [
        "Spending rose over 3 days in 2 categories since 2026-10-01.", "Рост за 3 дня в 2 категориях с 1 ноября.",
        "This one is the largest of 2 records.", "Одна из 2 записей выше остальных.",
        "1 of 2 categories rose in 24 hours.", "Было 2 платежа и 1 покупка.",
        "Spending rose in 2026.", "Рост в сентябре 2026 года.", "It rose on September 1.",
        "It rose on September 1, 2026.", "Рост в течение 3-х дней с 1-го сентября.", "Рост в сентябре 2026.",
    ])
    func countsAndPeriodsInDigitsPass(text: String) async throws {
        let harness = try ConversationHarness { _ in .init(sentences: [.init(text: text, evidence: [])]) }
        let record = try await harness.ask()
        #expect(record.state == .validated)
        #expect(record.answer?.sentences.first?.parts == [.text(text)])
    }

    @Test func unknownCommitOutcomeClaimsNoResult() async throws {
        let harness = try ConversationHarness { prepared in
            let record = prepared?.conversation.records.first { $0.category?.id == harness_groceries(prepared) }
            let target = prepared?.conversation.categories.first { $0.name == "Taxi" }
            return .init(
                sentences: [.init(text: "This looks like taxi.", evidence: [record?.id ?? ""])],
                changes: [.init(record: record?.id ?? "", category: target?.id ?? "")])
        }
        let record = try await harness.ask()
        let change = try #require(record.answer?.changes.first)
        let fixture = harness.fixture
        let results = await NativeConversationApply.apply(
            [.init(change: change)], record: record, deviceID: fixture.entry.device, at: fixture.entry.instant,
            read: { try fixture.read }, commit: { _, _ in throw NativeAnalysisFailure.unknownOutcome })
        #expect(results[change.id] == .unknown)
    }

    @Test func failedTurnUnderAnotherSourceAlsoEndsTheThread() async throws {
        let harness = try ConversationHarness { _ in .init(sentences: [.init(text: "It was 5.", evidence: [])]) }
        let first = try await harness.ask()
        #expect(first.state == .refused)
        let fixture = harness.fixture
        let changed = try fixture.entry.read(
            fixture.book.applying(try fixture.expense(fixture.taxi, day: 12), at: fixture.entry.instant).book)
        await harness.repository.replace(changed)
        await #expect(throws: NativeAnalysisFailure.threadChanged) {
            _ = try await harness.service.prepare(
                try fixture.request(conversation: "More?", thread: first.prepared.request.run.conversation.id))
        }
    }

    @Test func answerWithoutAnySentenceIsInvalid() async throws {
        let harness = try ConversationHarness { _ in .init(sentences: []) }
        let record = try await harness.ask()
        #expect(record.failure == .invalidOutput)
        #expect(record.answer == nil)
    }

    @Test func unknownEvidenceIsInvalid() async throws {
        let harness = try ConversationHarness { _ in
            .init(sentences: [.init(text: "Spending rose.", evidence: ["r999"])])
        }
        let record = try await harness.ask()
        #expect(record.failure == .invalidOutput)
    }

    @Test func ledgerChangeDuringGenerationStopsTheAnswer() async throws {
        let harness = try ConversationHarness(
            onCall: { await $0.replace($1) },
            reply: { prepared in
                let id = valueID(prepared, name: "Groceries")
                return .init(sentences: [.init(text: "Rose to {\(id)}.", evidence: [id])])
            })
        let record = try await harness.ask()
        #expect(record.failure == .staleReview)
        #expect(record.answer == nil)
    }

    @Test func followUpJoinsTheThreadAndChangedSourceIsRefused() async throws {
        let harness = try ConversationHarness { prepared in
            let id = valueID(prepared, name: "Groceries")
            return .init(sentences: [.init(text: "Rose to {\(id)}.", evidence: [id])])
        }
        let first = try await harness.ask("Why did I spend more?")
        let thread = first.prepared.request.run.conversation.id
        let second = try await harness.ask("And taxi?", thread: thread)
        #expect(second.prepared.request.run.conversation.id == thread)
        #expect(second.prepared.request.run.id != first.prepared.request.run.id)
        #expect(second.prepared.conversation.thread.map(\.question) == ["Why did I spend more?"])
        let prompt = try #require(await harness.model.prompts.last)
        #expect(prompt.contains("Why did I spend more?"))
        #expect(prompt.contains("And taxi?"))

        let fixture = harness.fixture
        let changed = try fixture.entry.read(
            fixture.book.applying(
                try fixture.expense(fixture.taxi, day: 12), at: fixture.entry.instant
            ).book)
        await harness.repository.replace(changed)
        await #expect(throws: NativeAnalysisFailure.threadChanged) {
            _ = try await harness.service.prepare(try fixture.request(conversation: "More?", thread: thread))
        }
    }

    @Test func replyWithChangesNeverWritesAndApplySavesThroughTheReviewedCommand() async throws {
        let harness = try ConversationHarness { prepared in
            let record = prepared?.conversation.records.first { $0.category?.id == harness_groceries(prepared) }
            let target = prepared?.conversation.categories.first { $0.name == "Taxi" }
            return .init(
                sentences: [.init(text: "One record looks like taxi.", evidence: [record?.id ?? "missing"])],
                changes: [.init(record: record?.id ?? "missing", category: target?.id ?? "missing")])
        }
        let record = try await harness.ask()
        #expect(record.state == .validated)
        #expect(await harness.repository.commits == 0)
        let change = try #require(record.answer?.changes.first)
        #expect(change.before?.id == harness.fixture.groceries.id)
        #expect(change.after?.id == harness.fixture.taxi.id)

        var book = harness.fixture.book
        let fixture = harness.fixture
        var commits = 0
        let results = await NativeConversationApply.apply(
            [.init(change: change)], record: record, deviceID: fixture.entry.device, at: fixture.entry.instant,
            read: { try fixture.entry.read(book) },
            commit: { command, _ in
                commits += 1
                book = try book.applying(command, at: fixture.entry.instant).book
            })
        #expect(results[change.id] == .saved)
        #expect(commits == 1)
        let saved = try #require(book.events.first { $0.id == change.record.id })
        #expect(saved.content.classifications.first?.category?.id == fixture.taxi.id)
    }

    @Test func changedRecordIsAConflictAndExcludedRowIsNotChanged() async throws {
        let harness = try ConversationHarness { prepared in
            let records = prepared?.conversation.records ?? []
            let target = prepared?.conversation.categories.first { $0.name == "Taxi" }
            let groceries = records.filter { $0.category?.id == harness_groceries(prepared) }
            return .init(
                sentences: [.init(text: "These look like taxi.", evidence: groceries.map(\.id))],
                changes: groceries.map { .init(record: $0.id, category: target?.id ?? "missing") })
        }
        let record = try await harness.ask()
        let change = try #require(record.answer?.changes.first)
        let fixture = harness.fixture
        // The record changes after the run: its revision no longer matches the proposal.
        let plan = try NativeRecordEdit.prepare(
            .category(nil), records: [change.record], book: fixture.book, deviceID: fixture.entry.device,
            operationID: UUID(), at: fixture.entry.instant)
        var book = try fixture.book.applying(try #require(plan.command), at: fixture.entry.instant).book
        let current = book
        var commits = 0
        let conflict = await NativeConversationApply.apply(
            [.init(change: change)], record: record, deviceID: fixture.entry.device, at: fixture.entry.instant,
            read: { try fixture.entry.read(current) },
            commit: { command, _ in
                commits += 1
                book = try book.applying(command, at: fixture.entry.instant).book
            })
        #expect(conflict[change.id] == .notChanged(.conflict))
        let excluded = await NativeConversationApply.apply(
            [.init(change: change, included: false)], record: record, deviceID: fixture.entry.device,
            at: fixture.entry.instant,
            read: { try fixture.entry.read(current) }, commit: { _, _ in commits += 1 })
        #expect(excluded[change.id] == .notChanged(.excluded))
        #expect(commits == 0)
    }

    @Test func aFailedRowDoesNotHideASavedRow() async throws {
        let harness = try ConversationHarness { prepared in
            let records = prepared?.conversation.records ?? []
            let target = prepared?.conversation.categories.first { $0.name == "Taxi" }
            let groceries = records.filter { $0.category?.id == harness_groceries(prepared) }
            let taxi = records.filter { $0.category?.id == target?.category.id }
            let groceriesTarget = prepared?.conversation.categories.first { $0.name == "Groceries" }
            return .init(
                sentences: [.init(text: "2 records look wrong.", evidence: (groceries + taxi).map(\.id))],
                changes: groceries.prefix(1).map { .init(record: $0.id, category: target?.id ?? "") }
                    + taxi.prefix(1).map { .init(record: $0.id, category: groceriesTarget?.id ?? "") })
        }
        let record = try await harness.ask()
        let changes = try #require(record.answer?.changes)
        #expect(changes.count == 2)
        let fixture = harness.fixture
        var book = fixture.book
        var calls = 0
        let results = await NativeConversationApply.apply(
            changes.map { .init(change: $0) }, record: record, deviceID: fixture.entry.device,
            at: fixture.entry.instant,
            read: { try fixture.entry.read(book) },
            commit: { command, _ in
                calls += 1
                if calls == 2 { throw DomainValidationError.invalidState("storage") }
                book = try book.applying(command, at: fixture.entry.instant).book
            })
        #expect(results[changes[0].id] == .saved)
        #expect(results[changes[1].id] == .notSaved)

        // A cancelled task, for example a closed preview, stops before the next row. That row claims no result.
        // The cancellation runs in a child task: a cancelled test task counts as a skipped test on the Simulator.
        let firstChange = changes[0].id
        let (stopped, stoppedCalls) = await Task {
            var cancelledBook = fixture.book
            var calls = 0
            let stopped = await NativeConversationApply.apply(
                changes.map { .init(change: $0) }, record: record, deviceID: fixture.entry.device,
                at: fixture.entry.instant,
                read: { try fixture.entry.read(cancelledBook) },
                commit: { command, _ in
                    calls += 1
                    cancelledBook = try cancelledBook.applying(command, at: fixture.entry.instant).book
                    withUnsafeCurrentTask { $0?.cancel() }
                })
            return (stopped, calls)
        }.value
        #expect(stopped == [firstChange: .saved])
        #expect(stoppedCalls == 1)
    }

    @Test func editedCategoryIsTheOneThatIsSaved() async throws {
        let harness = try ConversationHarness { prepared in
            let record = prepared?.conversation.records.first { $0.category?.id == harness_groceries(prepared) }
            let target = prepared?.conversation.categories.first { $0.name == "Taxi" }
            return .init(
                sentences: [.init(text: "This looks like taxi.", evidence: [record?.id ?? ""])],
                changes: [.init(record: record?.id ?? "", category: target?.id ?? "")])
        }
        let record = try await harness.ask()
        let change = try #require(record.answer?.changes.first)
        let fixture = harness.fixture
        var book = fixture.book
        let results = await NativeConversationApply.apply(
            [.init(change: change, category: nil)], record: record, deviceID: fixture.entry.device,
            at: fixture.entry.instant,
            read: { try fixture.entry.read(book) },
            commit: { command, _ in book = try book.applying(command, at: fixture.entry.instant).book })
        #expect(results[change.id] == .saved)
        let saved = try #require(book.events.first { $0.id == change.record.id })
        #expect(saved.content.classifications.first?.category == nil)
    }
}

private func harness_groceries(_ prepared: NativeAnalysisPrepared?) -> EntityID<VeyrandiCore.Category>? {
    prepared?.conversation.categories.first { $0.name == "Groceries" }?.category.id
}
