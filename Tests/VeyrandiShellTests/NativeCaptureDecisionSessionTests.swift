import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

private struct NoRecognizer: NativeCaptureTextRecognizer {
    func recognize(imageData: Data, crop: NativeCaptureCrop) -> NativeCaptureDocumentText {
        .init(text: "", pageCount: 1)
    }
    func read(fileAt url: URL) -> NativeCaptureDocumentText {
        .init(text: "City utilities\nInvoice\nDue date 15.10.2026\nTotal due 80.00 EUR", pageCount: 1)
    }
}

private actor VoiceAccess {
    var denied = false
    var readiness = NativeCaptureVoiceReadiness.ready
    func set(denied: Bool) { self.denied = denied }
}

private struct ScriptedTranscriber: NativeCaptureTranscriber {
    let access: VoiceAccess
    func readiness(localeIdentifier: String) async -> NativeCaptureVoiceReadiness { await access.readiness }
    func microphoneDenied() async -> Bool { await access.denied }
    func install(localeIdentifier: String) {}
    func transcribe(
        localeIdentifier: String, onEvent: @escaping @Sendable (NativeCaptureTranscriptEvent) async -> Void
    ) {}
    func finish() {}
}

private struct OffRouting: NativeCaptureCloudRouting {
    func current() async -> NativeCaptureCloudRoute? { nil }
    func analysisIsOff() async -> Bool { true }
}

@MainActor
struct NativeCaptureDecisionSessionTests {
    private let today: FinancialDate
    private let locale = Locale(identifier: "en_US")

    init() throws { today = try FinancialDate(year: 2026, month: 9, day: 24) }

    private func session(source: NativeCaptureSource = .text) async throws -> (
        NativeCaptureSession, EntryTestRepository
    ) {
        let space = SpaceID(), instant = Date(timeIntervalSince1970: 1_790_208_000)
        let setup = NativeAccountSetup()
        let command = try setup.command(
            .init(name: "Source", type: .bank, opening: Money("500", currency: .eur), date: today),
            spaceID: space, deviceID: UUID(), instant: instant)
        let book = try LedgerBook(spaceID: space).applying(command, at: instant).book
        let repository = try EntryTestRepository(book)
        let reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: EntryTestDraftStore(),
            entryDefaultsStore: EntryTestDefaultsStore(
                try .init(defaultUnits: [.init(spaceID: space, id: setup.unitID)])),
            reviewStore: reviews, planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID(), now: Date.init)
        await ledger.load()
        let services = NativeCaptureServices(
            onDevice: NativeCaptureRulesExtractor(), recognizer: NoRecognizer(),
            transcriber: ScriptedTranscriber(access: VoiceAccess()))
        let session = NativeCaptureSession(source: source, ledger: ledger, services: services)
        await session.loadDefaults()
        return (session, repository)
    }

    private func analyze(_ session: NativeCaptureSession, _ text: String) async throws {
        session.text = text
        session.analyze(today: today, locale: locale)
        try await waitForReview(session)
    }

    private func waitForReview(_ session: NativeCaptureSession) async throws {
        for _ in 0..<2000 where session.phase != .review && session.failure == nil { await Task.yield() }
        try #require(session.phase == .review)
    }

    @Test func aPossibleDuplicateStaysOutOfSaveUntilKeepBoth() async throws {
        let (session, repository) = try await session()
        try await analyze(session, "coffee 4.50")
        await session.save(today: today, locale: locale)
        #expect(session.phase == .saved)
        #expect(await repository.commands.count == 1)

        try await analyze(session, "coffee 4.50, lunch 12")
        let coffee = try #require(session.cards.first), lunch = try #require(session.cards.last)
        #expect(session.duplicate(of: coffee) != nil)
        #expect(session.needsDecision(coffee))
        #expect(session.selected == [lunch.id], "The duplicate starts unchecked")

        session.selected.insert(coffee.id)
        session.remove(lunch)
        await session.save(today: today, locale: locale)
        #expect(await repository.commands.count == 1, "An unanswered duplicate does not save")

        session.keepBoth(coffee)
        #expect(session.duplicate(of: coffee) == nil)
        #expect(session.selected == [coffee.id])
        await session.save(today: today, locale: locale)
        #expect(await repository.commands.count == 2)
    }

    @Test func correctionsCheckDuplicatesAgainAndKeepTheSourceQuote() async throws {
        let (session, repository) = try await session()
        try await analyze(session, "coffee 4.50, lunch 12")
        let first = try #require(session.cards.first)
        let last = try #require(session.cards.last)
        session.revise(
            last, name: first.item.name, kind: .expense, amount: try Money("4.50", currency: .eur), date: today)
        let changed = try #require(session.cards.last)
        #expect(changed.item.quote == last.item.quote)
        #expect(session.needsDecision(changed))
        #expect(session.selected == [first.id])
        session.keepBoth(changed)
        session.revise(changed, name: "Lunch", kind: .income, amount: try Money("12.05", currency: .eur), date: today)
        let corrected = try #require(session.cards.last)
        #expect(corrected.item.kind == .income)
        #expect(corrected.category == nil)
        #expect(NativeCaptureReview.money(corrected, unit: session.unit) == (try Money("12.05", currency: .eur)))
        #expect(!session.needsDecision(corrected))
        #expect(await repository.commands.isEmpty)
    }

    @Test func removingTheEarlierDraftClearsTheDuplicate() async throws {
        let (session, _) = try await session()
        try await analyze(session, "coffee 4.50, coffee 4.50")
        let first = try #require(session.cards.first), second = try #require(session.cards.last)
        #expect(session.duplicate(of: second)?.isEarlierDraft == true)
        #expect(session.selected == [first.id])
        session.remove(first)
        #expect(session.duplicate(of: second) == nil)
    }

    @Test func anInvoiceWaitsForTheRecordedAnswer() async throws {
        let (session, repository) = try await session(source: .document)
        session.readFile(URL(fileURLWithPath: "/invoice.pdf"), today: today, locale: locale)
        try await waitForReview(session)
        let card = try #require(session.cards.first)
        #expect(session.needsDecision(card))
        #expect(session.selected.isEmpty)
        session.selected.insert(card.id)
        await session.save(today: today, locale: locale)
        #expect(await repository.commands.isEmpty, "An unanswered invoice does not save")

        session.selected = []
        session.recordInvoice(card, today: today)
        let answered = try #require(session.cards.first)
        #expect(!session.needsDecision(answered))
        #expect(answered.item.date == today)
        #expect(session.selected == [card.id])
        await session.save(today: today, locale: locale)
        #expect(await repository.commands.count == 1)
    }

    @Test func anInvoicePlannedAnswerSavesOnePlanOnItsDueDate() async throws {
        let (session, repository) = try await session(source: .document)
        session.readFile(URL(fileURLWithPath: "/invoice.pdf"), today: today, locale: locale)
        try await waitForReview(session)
        let card = try #require(session.cards.first)
        session.planCard(card, today: today)
        let answered = try #require(session.cards.first)
        #expect(answered.planned)
        #expect(!session.needsDecision(answered))
        #expect(session.selected == [card.id])
        await session.save(today: today, locale: locale)
        #expect(session.phase == .saved)
        #expect(await repository.commands.count == 1)
        let plan = try #require(session.ledger.book?.planning.repeatingPayments.first)
        let terms = try #require(plan.terms.first)
        let due = try FinancialDate(year: 2026, month: 10, day: 15)
        #expect(terms.amount == (try Money("80.00", currency: .eur)))
        #expect(terms.recurrence.terms.effective.start == due)
        #expect(terms.recurrence.terms.effective.end == due, "An invoice is one planned payment")
        #expect(plan.rule.name == "City utilities")
        #expect(session.ledger.book?.events.isEmpty ?? false, "A planned answer records no payment")
    }

    @Test func aMonthlyCardSavesARepeatingPlan() async throws {
        let (session, repository) = try await session()
        try await analyze(session, "rent 700 every month")
        let card = try #require(session.cards.first)
        #expect(session.selected.isEmpty, "A repeat is a plan, so the card starts unchecked")
        session.planCard(card, today: today)
        await session.save(today: today, locale: locale)
        #expect(await repository.commands.count == 1)
        let plan = try #require(session.ledger.book?.planning.repeatingPayments.first)
        let terms = try #require(plan.terms.first)
        #expect(terms.recurrence.terms.settings.schedule == .monthly(every: 1, day: 24))
        #expect(terms.recurrence.terms.effective.start == today)
        #expect(terms.recurrence.terms.effective.end != today, "A monthly plan repeats")
    }

    @Test func anUnclearRepeatOffersNoPlannedAnswer() async throws {
        let (session, repository) = try await session()
        try await analyze(session, "rent 700 regularly")
        let card = try #require(session.cards.first)
        #expect(!NativeCaptureReview.canPlan(card))
        session.planCard(card, today: today)
        #expect(session.cards.first?.planned == false)
        session.selected.insert(card.id)
        await session.save(today: today, locale: locale)
        #expect(await repository.commands.isEmpty)
    }

    @Test func theMethodStateFollowsPermissionWhenThePersonReturnsFromSettings() async throws {
        let access = VoiceAccess()
        let services = NativeCaptureServices(
            onDevice: NativeCaptureRulesExtractor(), recognizer: NoRecognizer(),
            transcriber: ScriptedTranscriber(access: access))
        await access.set(denied: true)
        #expect(await services.methodState(.voice, locale: locale) == .microphoneOff)
        #expect(await services.methodState(.text, locale: locale) == .available)
        await access.set(denied: false)
        #expect(await services.methodState(.voice, locale: locale) == .available)
    }

    @Test func analysisOffStopsEveryAIMethod() async throws {
        let services = NativeCaptureServices(
            onDevice: NativeCaptureRulesExtractor(), recognizer: NoRecognizer(),
            transcriber: ScriptedTranscriber(access: VoiceAccess()), cloud: OffRouting())
        for source in NativeCaptureSource.allCases {
            #expect(await services.methodState(source, locale: locale) == .analysisOff)
        }
    }
}

#if os(iOS)
    extension NativeCaptureDecisionSessionTests {
        @Test(.timeLimit(.minutes(1))) func oldVoiceEventsDoNotReachTheReplacementRecording() async {
            let recorder = NativeCaptureVoiceRecorder()
            let source = VoiceRestartTranscriber()
            recorder.start(source, locale: locale)
            await source.waitForFirst()
            recorder.start(source, locale: locale)
            await source.releaseFirst()
            await until { recorder.state == .stopped }

            #expect(recorder.transcript == "current")
            #expect(recorder.failure == nil)
        }
    }

    private actor VoiceRestartTranscriber: NativeCaptureTranscriber {
        private let signal = AsyncStream<Void>.makeStream()
        private var first = true
        private var release: CheckedContinuation<Void, Never>?

        func readiness(localeIdentifier: String) -> NativeCaptureVoiceReadiness { .ready }
        func install(localeIdentifier: String) {}
        func finish() {}

        func waitForFirst() async {
            var iterator = signal.stream.makeAsyncIterator()
            _ = await iterator.next()
        }

        func releaseFirst() {
            release?.resume()
            release = nil
        }

        func transcribe(
            localeIdentifier: String, onEvent: @escaping @Sendable (NativeCaptureTranscriptEvent) async -> Void
        ) async throws {
            if first {
                first = false
                await withCheckedContinuation { continuation in
                    release = continuation
                    signal.continuation.yield()
                }
                await onEvent(.final("previous"))
                throw CancellationError()
            }
            await onEvent(.final("current"))
        }
    }
#endif
