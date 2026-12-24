import CoreGraphics
import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Ask AI presentation")
struct NativeAskAIPresentationTests {
    @Test("A data-path line carries the glyph of its route")
    func dataPathGlyphs() {
        #expect(NativeDataPath.device.symbol == "lock")
        #expect(NativeDataPath.cloud.symbol == "arrow.up.right")
        #expect(NativeDataPath(cloud: false) == .device && NativeDataPath(cloud: true) == .cloud)
    }

    @Test("No sparkle glyph remains in the app layer")
    func noSparkles() throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Sources/VeyrandiUI")
            .standardized
        let files = try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil))
        var found: [String] = []
        for case let url as URL in files where url.pathExtension == "swift" {
            if try String(contentsOf: url, encoding: .utf8).contains("\"sparkles\"") {
                found.append(url.lastPathComponent)
            }
        }
        #expect(found.isEmpty, "Sparkles in \(found)")
    }

    @Test("A suggestion is a plain sentence; hidden mode keeps its words and drops its figure")
    func suggestionText() throws {
        let english = Localizer(locale: .init(identifier: "en_US"))
        let russian = Localizer(locale: .init(identifier: "ru_RU"))
        let rose = NativeAskAISuggestion.rose(
            category: "Groceries", change: try Money("30.00", currency: .eur), estimated: false)
        let shown = NativeAskAISuggestionText.question(rose, hidden: false, say: english)
        #expect(shown.hasPrefix("Why did Groceries rise by ") && shown.contains("30"))
        #expect(NativeAskAISuggestionText.question(rose, hidden: true, say: english) == "Why did Groceries rise?")
        #expect(
            NativeAskAISuggestionText.question(rose, hidden: true, say: russian)
                == "Почему расходы в категории «Groceries» выросли?")
        #expect(
            NativeAskAISuggestionText.question(.spending, hidden: true, say: english)
                == "What did I spend in this period?")
        let largest = NativeAskAISuggestion.largest(
            category: "Taxi", amount: try Money("70.00", currency: .eur), estimated: false)
        #expect(
            NativeAskAISuggestionText.question(largest, hidden: true, say: english)
                == "Why is Taxi my largest category?")
        let subscriptions = NativeAskAISuggestion.subscriptions(try Money("9.99", currency: .eur))
        #expect(NativeAskAISuggestionText.question(subscriptions, hidden: false, say: english).contains("9.99"))
        #expect(
            NativeAskAISuggestionText.question(subscriptions, hidden: true, say: english)
                == "What do my subscriptions cost in the next 30 days?")
        #expect(NativeAskAISuggestionText.sent(rose, say: english) == "Why did Groceries rise?")
        #expect(!NativeAskAISuggestionText.sent(subscriptions, say: english).contains("9.99"))
    }

    @Test("A question uses the analysis language and keeps the interface region when the language is the same")
    func questionLanguage() throws {
        let georgia = Locale(identifier: "ru_GE")
        #expect(NativeAskAISuggestionText.localizer(.russian, interface: georgia).locale == georgia)
        let english = NativeAskAISuggestionText.localizer(.english, interface: georgia)
        #expect(NativeAskAISuggestionText.sent(.spending, say: english) == "What did I spend in this period?")
    }

    @Test("The sleeping mark lies flat, the awake mark is the whole orb")
    func restingMark() {
        let whole = OrbGeometry.frame(state: .weaving, size: .regular, time: 0)
        #expect(AskAIOrbShape.frame(rise: 1, time: 0) == whole)
        let asleep = AskAIOrbShape.frame(rise: 0, time: 0)
        #expect(asleep.dots.count == whole.dots.count)
        #expect(asleep.dots.allSatisfy { abs($0.point.vertical - AskAIOrbShape.floor) < 0.000_1 })
    }

    @Test("The arrival starts empty, reaches each line of the text, and ends with the whole text")
    func arrival() {
        let size = CGSize(width: 320, height: 240)
        let landings = AskAIOrbShape.landings(in: size, line: 24, orb: 64)
        #expect(Set(landings.map(\.end.y)).count == 10)
        #expect(landings.allSatisfy { (0...size.width).contains($0.end.x) && $0.opacity(at: 1) == 0 })
        for place in [0, 0.5, 1] {
            #expect(AskAIOrbShape.ink(at: place, progress: 0) == 0)
            #expect(AskAIOrbShape.ink(at: place, progress: 1) == 1)
        }
        #expect(AskAIOrbShape.ink(at: 0, progress: 0.4) > AskAIOrbShape.ink(at: 1, progress: 0.4))
        #expect(AskAIOrbShape.landings(in: .zero, line: 24, orb: 64).isEmpty)
    }

    @Test("The provenance footer names the record count and the route; Russian has its own words")
    func provenanceFooter() {
        let english = Localizer(locale: .init(identifier: "en_US"))
        let russian = Localizer(locale: .init(identifier: "ru_RU"))
        #expect(
            NativeAnalysisProvenanceText.line(records: 23, provider: nil, say: english)
                == "Checked against 23 records · On this device")
        #expect(
            NativeAnalysisProvenanceText.line(records: 1, provider: .openAI, say: english)
                == "Checked against 1 record · OpenAI")
        #expect(
            NativeAnalysisProvenanceText.line(records: 2, provider: nil, say: russian)
                == "Проверено по 2 записям · На этом устройстве")
    }

    @MainActor
    @Test("A card clears pending automatic questions and keeps its accounts, dates and import choice")
    func cardScope() async throws {
        let (read, dataset) = try await SeededOverview.seeded()
        let movement = try #require(read.ledger.events.first?.movements.first)
        let unit = try #require(read.ledger.units.first { $0.id == movement.accountUnit.id })
        let today = dataset.referenceDate
        var filter = NativeAnalyticsFilter()
        filter.account = unit.account.id
        let input = try NativeAnalyticsInput(
            read: read, scope: .init(range: .month, containing: today, firstWeekday: 1), today: today,
            reportingCurrency: dataset.reportingCurrency, rates: dataset.manualRates().map(\.basis),
            filter: filter, includesImported: false)
        let comparison = try #require(try NativeAnalyticsProjection.calculate(input).comparison)
        let state = makeShellState()
        state.askAbout(.init(restoring: try await NativeAnalysisSessionFixture().prepared()))
        #expect(state.pendingAIScope?.repeatedQuestion != nil)
        state.pendingAIReview = .init(policy: UUID(), period: today, monthly: true)
        state.askAbout(.init(weeks: comparison, input: input))
        let scope = try #require(state.pendingAIScope)
        #expect(scope.repeatedQuestion == nil)
        #expect(state.pendingAIReview == nil)
        #expect(scope.basis == read.basis)
        #expect(scope.current == comparison.second)
        #expect(scope.previous == comparison.first)
        #expect(scope.units == Set(read.ledger.units.filter { $0.account == unit.account }.map(\.id)))
        #expect(scope.spending.period == .weeks(ending: comparison.second.end, includesImported: false, category: nil))
        #expect(scope.spending.rates == input.rates)
        let refreshed = scope.spendingForReview(rates: [])
        #expect(refreshed.rates.isEmpty)
        #expect(refreshed.currency == scope.spending.currency)
        #expect(refreshed.period == scope.spending.period)
    }

    @MainActor
    @Test("A repeated question waits for the session, the ledger and account disclosure")
    func repeatedQuestionWaitsForDisclosure() async throws {
        let state = makeShellState()
        let fixture = try NativeAnalysisSessionFixture(currencies: [.eur, .eur])
        let scope = ShellAIScopeRequest(restoring: try await fixture.prepared())
        state.askAbout(scope)
        #expect(state.pendingAIScope?.available(busy: true, ready: true, read: fixture.read, hidden: false) == nil)
        #expect(state.pendingAIScope?.available(busy: false, ready: false, read: fixture.read, hidden: false) == nil)
        #expect(state.pendingAIScope?.available(busy: false, ready: true, read: nil, hidden: false) == nil)
        #expect(state.pendingAIScope?.available(busy: false, ready: true, read: fixture.read, hidden: true) == nil)
        #expect(state.pendingAIScope == scope)
        #expect(state.pendingAIScope?.available(busy: false, ready: true, read: fixture.read, hidden: false) == scope)
    }

    @MainActor
    @Test("Ask again from a run opens Ask AI with its question")
    func askAgain() async throws {
        let state = makeShellState()
        let prepared = try await NativeAnalysisSessionFixture().prepared()
        let year = try NativeSubscriptionPlan.window(after: prepared.request.cutoff)
        state.askAbout(.init(year: year, basis: prepared.source, cutoff: prepared.request.cutoff, currency: .usd))
        state.askAbout(.init(restoring: prepared))
        let scope = try #require(state.pendingAIScope)
        #expect(scope.repeatedQuestion == "How much?")
        #expect(scope.domains == prepared.request.domains)
        #expect(scope.units == prepared.request.selectedUnits)
        #expect(scope.cutoff == prepared.request.cutoff)
        #expect(scope.current == prepared.spending.window.current)
        #expect(scope.previous == prepared.spending.window.previous)
        #expect(scope.spending == prepared.request.spending)
        #expect(try scope.requiresNewReview(for: prepared.source))
        #expect(state.path(for: .analytics).last == .analytics(.askAI))
    }
}

@Suite("Orb voice level")
struct OrbVoiceLevelTests {
    @Test("The level widens only the listening wave, and a rest level keeps the frame")
    func geometry() {
        let rest = OrbGeometry.frame(state: .listening, size: .regular, time: 0.6)
        #expect(OrbGeometry.frame(state: .listening, size: .regular, time: 0.6, level: 0) == rest)
        #expect(OrbGeometry.frame(state: .listening, size: .regular, time: 0.6, level: 1) != rest)
        #expect(
            OrbGeometry.frame(state: .listening, size: .regular, time: 0.6, level: 5)
                == OrbGeometry.frame(state: .listening, size: .regular, time: 0.6, level: 1))
        let search = OrbGeometry.frame(state: .searching, size: .regular, time: 0.6)
        #expect(OrbGeometry.frame(state: .searching, size: .regular, time: 0.6, level: 1) == search)
    }

    @Test("The level rises when a word arrives and returns to rest when none arrives")
    func decay() {
        let start = Date(timeIntervalSince1970: 1_000)
        var voice = OrbVoiceLevel()
        #expect(voice.level(at: start) == 0)
        voice.heard(at: start)
        #expect(voice.level(at: start) == 1)
        let middle = voice.level(at: start.addingTimeInterval(OrbVoiceLevel.decay / 2))
        #expect(middle > 0 && middle < 1)
        #expect(voice.level(at: start.addingTimeInterval(OrbVoiceLevel.decay)) == 0)
        #expect(OrbVoiceLevel.wordCount("one two  three") == 3)
    }
}

extension NativeAskAIPresentationTests {
    @Test func onlyHistoricalComparisonsIncludeArchivedUnits() throws {
        let space = SpaceID()
        let stamp = try RecordMetadata(spaceID: space, createdAt: Date(), state: .archived)
        let account = try Account(metadata: stamp, name: "Former account", type: .cash)
        let unit = try AccountUnit(metadata: stamp, account: .init(spaceID: space, id: account.id), currency: .eur)
        let book = try LedgerBook(spaceID: space, accounts: [account], units: [unit])
        let read = try FinancialEngineRead(
            ledger: book,
            basis: .init(
                spaceID: space, principal: .init(), storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: space, generation: .initial)))
        let current = NativeAnalysisAccountDisclosure(read: read, hidden: false)
        let weeks = NativeAnalysisAccountDisclosure(read: read, hidden: false, includingArchived: true)
        #expect(!current.permits([unit.id]))
        #expect(weeks.permits([unit.id]))
    }

    @Test func anOldCardRequiresReviewInTheSameStoreAndCannotReuseWorkFacts() throws {
        let fixture = try NativeAnalysisSessionFixture()
        let basis = fixture.read.basis, day = fixture.request.cutoff
        let year = try NativeSubscriptionPlan.window(after: day)
        let forecast = ShellAIScopeRequest(year: year, basis: basis, cutoff: day, currency: .eur)
        #expect(try !forecast.requiresNewReview(for: basis))
        let later = try CalculationReadBasis(
            spaceID: basis.spaceID, principal: basis.principal, storeID: basis.storeID,
            storeGeneration: basis.storeGeneration.advanced(), accessRevision: basis.accessRevision)
        #expect(try forecast.requiresNewReview(for: later))
        let other = try CalculationReadBasis(
            spaceID: basis.spaceID, principal: basis.principal, storeID: UUID(),
            storeGeneration: later.storeGeneration, accessRevision: basis.accessRevision)
        #expect(throws: NativeAnalysisFailure.accessChanged) { try forecast.requiresNewReview(for: other) }
        let changed = try CalculationReadBasis(
            spaceID: basis.spaceID, principal: basis.principal, storeID: basis.storeID,
            storeGeneration: later.storeGeneration,
            accessRevision: .init(spaceID: basis.spaceID, generation: basis.accessRevision.generation.advanced()))
        #expect(throws: NativeAnalysisFailure.accessChanged) { try forecast.requiresNewReview(for: changed) }
        let work = try ShellAIScopeRequest(
            work: .init(
                cost: Money("10", currency: .eur), hours: ExactDecimal("1"), pay: .net,
                converted: false, rounded: false),
            period: .init(start: day, end: day), basis: basis, cutoff: day)
        #expect(work.units.isEmpty)
        #expect(throws: NativeAnalysisFailure.staleReview) { try work.requiresNewReview(for: later) }
    }
}
