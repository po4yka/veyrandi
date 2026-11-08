import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Records the reply of the model and serves a fixed book; no write happens during generation.
private actor ProposalModel: NativeAnalysisModel {
    private(set) var prompts: [String] = []
    private let reply: @Sendable (NativeConversationInput) -> NativeConversationReply
    init(reply: @escaping @Sendable (NativeConversationInput) -> NativeConversationReply) { self.reply = reply }
    func readiness(language: NativeAnalysisLanguage) -> NativeAnalysisReadiness {
        .available(.init(contextSize: 4_096, runtime: "Synthetic"))
    }
    func converse(_ input: NativeConversationInput) async throws -> NativeAnalysisSelection {
        prompts.append(String(bytes: try input.prompt(), encoding: .utf8) ?? "")
        return .init(reply: reply(input))
    }
}

private actor ProposalRepository: LedgerRepository {
    let value: FinancialEngineRead
    init(_ value: FinancialEngineRead) { self.value = value }
    func read(spaceID: SpaceID) -> FinancialEngineRead { value }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) throws -> LedgerCommitAcceptance {
        throw DomainValidationError.invalidState("no write in generation")
    }
}

/// A book with a tag and a groceries expense on 24 Sep, the opening day of both euro accounts.
private struct ProposalFixture {
    let spending: SpendingFixture
    let trip: VeyrandiCore.Tag
    let book: LedgerBook
    var entry: NativeEntryFixture { spending.entry }

    init() throws {
        spending = try SpendingFixture()
        let entry = spending.entry
        trip = try VeyrandiCore.Tag(metadata: entry.source.metadata, name: "Trip")
        var book = try spending.book.applying(entry.command("tag", [.tag(trip)]), at: entry.instant).book
        book = try book.applying(
            try spending.expense(spending.groceries, day: 24, read: try entry.read(book)), at: entry.instant
        ).book
        self.book = book
    }

    var units: Set<EntityID<AccountUnit>> { [entry.sourceUnit.id, entry.destinationUnit.id] }

    func ask(
        _ reply: @escaping @Sendable (NativeConversationInput) -> NativeConversationReply
    ) async throws -> (NativeAnalysisRecord, ProposalModel) {
        let model = ProposalModel(reply: reply)
        let service = NativeAnalysisService(
            repository: ProposalRepository(try entry.read(book)), model: model, history: SpendingHistory())
        let prepared = try await service.prepare(try spending.request(units: units, conversation: "Tidy my records"))
        guard case .saved(let record, _) = try await service.perform(prepared) else {
            throw NativeAnalysisFailure.generationFailed
        }
        return (record, model)
    }

    func apply(_ change: NativeConversationChange, record: NativeAnalysisRecord) async -> (
        [String: NativeChangeResult], LedgerBook
    ) {
        var book = book
        let entry = entry
        let results = await NativeConversationApply.apply(
            [.init(change: change)], record: record, deviceID: entry.device, at: entry.instant,
            read: { try entry.read(book) },
            commit: { command, _ in book = try book.applying(command, at: entry.instant).book })
        return (results, book)
    }
}

extension SpendingFixture {
    func expense(_ category: VeyrandiCore.Category, day: Int, read: FinancialEngineRead) throws -> LedgerCommand {
        var draft = NativeEntryDraft(spaceID: entry.space, date: try FinancialDate(year: 2026, month: 9, day: day))
        draft.source = .init(spaceID: entry.space, id: entry.sourceUnit.id)
        draft.category = .init(spaceID: entry.space, id: category.id)
        return try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("5.00", currency: .eur)), read: read,
            deviceID: entry.device, instant: entry.instant
        ).command
    }
}

private func newest(_ input: NativeConversationInput) -> NativeConversationRecord? {
    input.context.records.first { $0.date.day == 24 }
}

struct NativeConversationProposalTests {
    @Test func aTagProposalAddsTheTagOnlyThroughTheReviewedApply() async throws {
        let fixture = try ProposalFixture()
        let (record, model) = try await fixture.ask { input in
            let target = newest(input)
            let tag = input.context.tags.first { $0.name == "Trip" }
            return .init(
                sentences: [.init(text: "This was on the trip.", evidence: [target?.id ?? "missing"])],
                changes: [.init(record: target?.id ?? "missing", tags: [tag?.id ?? "missing"])])
        }
        #expect(record.state == .validated)
        let prompt = try #require(await model.prompts.first)
        #expect(prompt.contains("Trip"))
        let change = try #require(record.answer?.changes.first)
        let tag = ScopedReference<VeyrandiCore.Tag>(spaceID: fixture.entry.space, id: fixture.trip.id)
        #expect(change.edit == .addTags([.init(id: "t1", tag: tag, name: "Trip")]))

        let (results, book) = await fixture.apply(change, record: record)
        #expect(results[change.id] == .saved)
        let saved = try #require(book.events.first { $0.id == change.record.id })
        #expect(saved.eventTags == [tag])
    }

    @Test func anAccountMoveShowsItsBalanceEffectAndSavesThroughTheReviewedApply() async throws {
        let fixture = try ProposalFixture()
        let (record, model) = try await fixture.ask { input in
            let target = newest(input)
            let account = input.context.accounts.first { $0.name == "Destination" }
            return .init(
                sentences: [.init(text: "This was paid in cash.", evidence: [target?.id ?? "missing"])],
                changes: [.init(record: target?.id ?? "missing", account: account?.id ?? "missing")])
        }
        let prompt = try #require(await model.prompts.first)
        #expect(prompt.contains("Destination"))
        let change = try #require(record.answer?.changes.first)
        guard case .account(let source, let target) = change.edit else {
            Issue.record("expected an account move")
            return
        }
        #expect(source.unit.id == fixture.entry.sourceUnit.id)
        #expect(target.unit.id == fixture.entry.destinationUnit.id)

        // The balance effect comes from the ledger: the source gets the expense back, the destination pays it.
        let effects = try NativeConversationApply.balanceEffects(of: change, record: record, book: fixture.book)
        #expect(effects.count == 2)
        #expect(effects.first { $0.unit == source.unit }?.change == (try Money("5.00", currency: .eur)))
        #expect(effects.first { $0.unit == target.unit }?.change == (try Money("-5.00", currency: .eur)))

        let (results, book) = await fixture.apply(change, record: record)
        #expect(results[change.id] == .saved)
        let saved = try #require(book.events.first { $0.id == change.record.id })
        #expect(saved.movements.first?.accountUnit.id == fixture.entry.destinationUnit.id)
    }

    @Test func aMoveOfARecordBeforeTheOpeningsHasNoExactBalanceChange() async throws {
        let fixture = try ProposalFixture()
        // The 10 Sep groceries record is older than both openings on 24 Sep, so no balance counts it.
        let (record, _) = try await fixture.ask { input in
            let target = input.context.records.first { $0.date.day == 10 }
            let account = input.context.accounts.first { $0.name == "Destination" }
            return .init(
                sentences: [.init(text: "This was paid in cash.", evidence: [target?.id ?? "missing"])],
                changes: [.init(record: target?.id ?? "missing", account: account?.id ?? "missing")])
        }
        let change = try #require(record.answer?.changes.first)
        let effects = try NativeConversationApply.balanceEffects(of: change, record: record, book: fixture.book)
        #expect(effects.count == 2)
        #expect(effects.allSatisfy { $0.change == nil })
    }

    @Test(arguments: [
        NativeConversationReply.Change(record: "r1", tags: ["t99"]),
        .init(record: "r1", account: "a99"),
        .init(record: "r1", tags: []),
        .init(record: "r1", kind: "amount", category: "", tags: [], account: ""),
    ])
    func anUnknownTagAccountOrKindRefusesTheReply(_ change: NativeConversationReply.Change) async throws {
        let fixture = try ProposalFixture()
        let (record, _) = try await fixture.ask { _ in
            .init(sentences: [.init(text: "Look here.", evidence: [])], changes: [change])
        }
        #expect(record.state != .validated)
    }

    @Test func aMoveToAnAccountInAnotherCurrencyRefusesTheReply() async throws {
        let fixture = try ProposalFixture()
        let model = ProposalModel { input in
            let account = input.context.accounts.first { $0.name == "Dollars" }
            return .init(
                sentences: [.init(text: "Look here.", evidence: [])],
                changes: [.init(record: newest(input)?.id ?? "missing", account: account?.id ?? "missing")])
        }
        let service = NativeAnalysisService(
            repository: ProposalRepository(try fixture.entry.read(fixture.book)), model: model,
            history: SpendingHistory())
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(
                source: "Manual", date: fixture.entry.day, observedAt: fixture.entry.instant, manualOverride: true))
        let prepared = try await service.prepare(
            try fixture.spending.request(
                units: fixture.units.union([fixture.spending.dollars.id]),
                spending: .init(currency: .eur, rates: [rate]), conversation: "Tidy my records"))
        #expect(prepared.conversation.accounts.contains { $0.name == "Dollars" })
        guard case .saved(let record, _) = try await service.perform(prepared) else {
            Issue.record("expected a saved run")
            return
        }
        #expect(record.state != .validated)
    }
}
