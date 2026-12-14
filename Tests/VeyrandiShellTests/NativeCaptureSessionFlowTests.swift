import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

private actor ExtractionScript {
    enum Outcome: Sendable {
        case result(NativeCaptureResult)
        case failure(any Error)
        case held(NativeCaptureResult)
    }

    private var outcomes: [Outcome]
    private(set) var inputs: [NativeCaptureInput] = []
    private(set) var heldCallWasCancelled: Bool?
    private var gate: CheckedContinuation<Void, Never>?
    private var entered: CheckedContinuation<Void, Never>?
    private var isHolding = false

    init(_ outcomes: [Outcome]) { self.outcomes = outcomes }

    func next(_ input: NativeCaptureInput) async throws -> NativeCaptureResult {
        inputs.append(input)
        let outcome = outcomes.count > 1 ? outcomes.removeFirst() : outcomes[0]
        switch outcome {
        case .result(let result): return result
        case .failure(let error): throw error
        case .held(let result):
            await withCheckedContinuation { continuation in
                gate = continuation
                isHolding = true
                entered?.resume(); entered = nil
            }
            heldCallWasCancelled = Task.isCancelled
            return result
        }
    }

    func waitUntilHeld() async {
        if isHolding { return }
        await withCheckedContinuation { entered = $0 }
    }

    func release() { gate?.resume(); gate = nil; isHolding = false }

    func waitUntilReturned() async -> Bool {
        while heldCallWasCancelled == nil { await Task.yield() }
        return heldCallWasCancelled ?? false
    }
}

private struct ScriptedExtractor: NativeCaptureExtractor {
    let script: ExtractionScript
    func extract(_ input: NativeCaptureInput) async throws -> NativeCaptureResult { try await script.next(input) }
}

private struct StatementRecognizer: NativeCaptureTextRecognizer {
    func recognize(imageData: Data, crop: NativeCaptureCrop) -> NativeCaptureDocumentText {
        .init(text: "Cafe Lumen\nTotal 16.50", pageCount: 1)
    }
    func read(fileAt url: URL) throws -> NativeCaptureDocumentText {
        guard url.pathExtension == "pdf" else { throw NativeCaptureFailure.unsupported }
        return .init(text: "Lunch 12.00", pageCount: 2)
    }
}

private struct QuietTranscriber: NativeCaptureTranscriber {
    func readiness(localeIdentifier: String) -> NativeCaptureVoiceReadiness { .unsupported }
    func install(localeIdentifier: String) {}
    func transcribe(
        localeIdentifier: String, onEvent: @escaping @Sendable (NativeCaptureTranscriptEvent) async -> Void
    ) {}
    func finish() {}
}

private actor RefusingAttachmentStore: NativeAttachmentStore {
    private(set) var attempts: [String] = []
    func attachments(for owner: NativeAttachmentOwner) -> [NativeAttachment] { [] }
    func content(of attachment: EntityID<VeyrandiCore.Attachment>) throws -> Data {
        throw NativeAttachmentFailure.damaged
    }
    func add(
        _ data: Data, contentType: String, to owner: NativeAttachmentOwner, at instant: Date
    ) throws -> NativeAttachment {
        attempts.append(contentType)
        throw NativeAttachmentFailure.storeUnavailable
    }
    func remove(_ attachment: EntityID<VeyrandiCore.Attachment>) {}
}

private actor CountGate {
    private var gate: CheckedContinuation<Void, Never>?
    private var entered: CheckedContinuation<Void, Never>?
    private(set) var cancelled: Bool?

    func count(_ input: NativeCaptureInput) async -> Int? {
        await withCheckedContinuation { continuation in
            gate = continuation
            entered?.resume(); entered = nil
        }
        cancelled = Task.isCancelled
        return input.text.count
    }

    func waitUntilHeld() async {
        if gate != nil { return }
        await withCheckedContinuation { entered = $0 }
    }

    func release() { gate?.resume(); gate = nil }

    func waitUntilReturned() async -> Bool {
        while cancelled == nil { await Task.yield() }
        return cancelled ?? false
    }
}

private actor CaptureRouting: NativeCaptureCloudRouting {
    var route: NativeCaptureCloudRoute?
    func current() -> NativeCaptureCloudRoute? { route }
    func set(_ value: NativeCaptureCloudRoute?) { route = value }
}

private actor TripLinks {
    private(set) var tripIDs: [UUID?] = []
    func record(_ draft: NativeEntryDraft) { tripIDs.append(draft.overviewTripID) }
}

private func items(_ values: [(String, String?, String?)]) -> NativeCaptureResult {
    .init(
        items: values.map { name, amount, code in
            NativeCaptureItem(
                name: name, amount: amount.flatMap { try? ExactDecimal($0) }, currencyCode: code, date: nil,
                quote: name)
        })
}

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct NativeCaptureSessionFlowTests {
    private let today: FinancialDate
    private let locale = Locale(identifier: "en_US")
    private let space = SpaceID()
    private let euro = NativeAccountSetup(), dollar = NativeAccountSetup()
    private let instant = Date(timeIntervalSince1970: 1_790_208_000)
    private let eatingOut: VeyrandiCore.Category

    init() throws {
        today = try FinancialDate(year: 2026, month: 9, day: 24)
        eatingOut = try VeyrandiCore.Category(
            metadata: RecordMetadata(spaceID: space, createdAt: instant), name: "Eating out", color: .housing)
    }

    private struct Harness {
        let session: NativeCaptureSession
        let repository: EntryTestRepository
        let drafts: EntryTestDraftStore
        let defaults: EntryTestDefaultsStore
        let onDevice: ExtractionScript
        let cloud: ExtractionScript
    }

    private struct Cloud {
        var reviews = true
        var isDefault = false
        var count: (@Sendable (NativeCaptureInput) async throws -> Int?)?
    }

    private func harness(
        source: NativeCaptureSource = .text, onDevice: [ExtractionScript.Outcome] = [.result(.init(items: []))],
        cloud: Cloud? = nil, cloudOutcomes: [ExtractionScript.Outcome] = [.result(.init(items: []))],
        routingOverride: (any NativeCaptureCloudRouting)? = nil,
        attachments: (any NativeAttachmentStore)? = nil, linkTrip: ((NativeEntryDraft) async -> Bool)? = nil
    ) throws -> Harness {
        var book = try LedgerBook(spaceID: space)
        book = try book.applying(
            euro.command(
                .init(name: "Euro", type: .bank, opening: Money("500", currency: .eur), date: today),
                spaceID: space, deviceID: UUID(), instant: instant), at: instant
        ).book
        book = try book.applying(
            dollar.command(
                .init(name: "Dollar", type: .cash, opening: Money("80", currency: .usd), date: today),
                spaceID: space, deviceID: UUID(), instant: instant), at: instant
        ).book
        book = try book.applying(
            LedgerCommand(
                identity: CommandIdentity(payloadDigest: "catalog"), operations: [.category(eatingOut)],
                authorDeviceID: UUID(), detailedHistory: false), at: instant
        ).book
        let repository = try EntryTestRepository(book), drafts = EntryTestDraftStore()
        let defaults = EntryTestDefaultsStore(try .init(defaultUnits: [.init(spaceID: space, id: dollar.unitID)]))
        let reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: drafts, entryDefaultsStore: defaults, reviewStore: reviews,
            planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews), spaceID: space,
            deviceID: UUID(), now: Date.init)
        let onDeviceScript = ExtractionScript(onDevice), cloudScript = ExtractionScript(cloudOutcomes)
        let routing = cloud.map { cloud in
            NativeCaptureFixedRouting(
                .init(
                    recipient: .init(name: "Synthetic cloud", payer: "You"), reviewsBeforeSending: cloud.reviews,
                    extractor: ScriptedExtractor(script: cloudScript), isDefault: cloud.isDefault,
                    countTokens: cloud.count))
        }
        let services = NativeCaptureServices(
            onDevice: ScriptedExtractor(script: onDeviceScript), recognizer: StatementRecognizer(),
            transcriber: QuietTranscriber(), cloud: routingOverride ?? routing)
        let session = NativeCaptureSession(
            source: source, ledger: ledger, services: services, attachments: attachments,
            tripID: linkTrip == nil ? nil : UUID(), linkTrip: linkTrip.map { link in { draft, _ in await link(draft) } }
        )
        return .init(
            session: session, repository: repository, drafts: drafts, defaults: defaults, onDevice: onDeviceScript,
            cloud: cloudScript)
    }

    private func settle(_ condition: () -> Bool) async {
        while !condition() { await Task.yield() }
    }

    private func review(_ session: NativeCaptureSession, text: String = "Coffee 4.50") async {
        session.text = text
        session.analyze(today: today, locale: locale)
        await settle { session.phase == .review || session.failure != nil || session.envelope != nil }
    }

    @Test func defaultAccountComesFromTheStoreAndTheBookLoadsOnFirstUse() async throws {
        let harness = try harness()
        #expect(harness.session.units.isEmpty, "No book is open before the defaults load")
        #expect(harness.session.unit == nil)
        await harness.session.loadDefaults()
        #expect(harness.session.ledger.book != nil)
        #expect(harness.session.units.map(\.id) == [euro.unitID, dollar.unitID])
        #expect(harness.session.unitID == dollar.unitID)
        #expect(harness.session.route == .onDevice)
        #expect(harness.session.cloud == nil)
    }

    @Test func unreadableDefaultsRequireAnExplicitAccount() async throws {
        let harness = try harness()
        await harness.defaults.failRead(true)
        await harness.session.loadDefaults()
        #expect(harness.session.unitID == nil)
        #expect(harness.session.failure == .noAccount)
    }

    @Test func cloudRouteChosenAsTheAIRouteStartsTheCaptureOnceOnIt() async throws {
        let harness = try harness(cloud: .init(isDefault: true))
        await harness.session.loadDefaults()
        #expect(harness.session.route == .cloud)
        #expect(harness.session.cloud?.recipient.name == "Synthetic cloud")
        harness.session.route = .onDevice
        await harness.session.loadDefaults()
        #expect(harness.session.route == .onDevice)
    }

    @Test func reviewedCloudSendWaitsForTheDataReviewAndSendsNoFileName() async throws {
        let usage = try #require(NativeAIUsage.reported(inputTokens: 120, outputTokens: 30))
        var result = items([("Lunch", "12.00", nil)])
        result.usage = usage
        let harness = try harness(source: .document, cloud: .init(), cloudOutcomes: [.result(result)])
        await harness.session.loadDefaults()
        harness.session.route = .cloud
        let url = URL(filePath: "/synthetic/Synthetic statement.pdf")
        harness.session.readFile(url, today: today, locale: locale)
        #expect(harness.session.phase == .reading)
        #expect(harness.session.busy)
        await settle { harness.session.envelope != nil }
        #expect(harness.session.phase == .input)
        #expect(harness.session.documentName == "Synthetic statement")
        #expect(harness.session.pageCount == 2)
        #expect(harness.session.image == nil)
        #expect(harness.session.envelope?.payload == "Lunch 12.00")
        #expect(!harness.session.canCountTokens, "This recipient has no count endpoint")
        #expect(await harness.cloud.inputs.isEmpty, "Nothing leaves the device before Send")

        harness.session.send(harness.session.envelope)
        #expect(harness.session.envelope == nil)
        await settle { harness.session.phase == .review }
        let sent = await harness.cloud.inputs
        #expect(sent.map(\.text) == ["Lunch 12.00"])
        #expect(sent.map(\.documentName) == [nil])
        #expect(sent.map(\.pageCount) == [2])
        #expect(sent.map(\.categoryNames) == [["Eating out"]], "The analysis can name the book's expense categories")
        #expect(await harness.onDevice.inputs.isEmpty)
        #expect(harness.session.usage == usage)
        #expect(harness.session.cards.map(\.item.name) == ["Lunch"])
    }

    @Test func theDataReviewClosingAfterSendKeepsTheCloudRoute() async throws {
        let harness = try harness(
            onDevice: [.result(items([("Coffee", "4.50", nil)]))], cloud: .init(isDefault: true),
            cloudOutcomes: [.failure(NativeCaptureFailure.cloudOffline)])
        await harness.session.loadDefaults()
        await review(harness.session)
        harness.session.send(harness.session.envelope)
        harness.session.keepOnDevice(run: false)
        await settle { harness.session.failure != nil }
        #expect(harness.session.failure == .capture(.cloudOffline))
        #expect(harness.session.route == .cloud, "A failed cloud run does not switch routes")
        await review(harness.session)
        #expect(harness.session.envelope != nil, "The next run reviews the data again")
        #expect(await harness.onDevice.inputs.isEmpty)
    }

    @Test func keepOnDeviceClosesTheDataReviewWithoutSending() async throws {
        let harness = try harness(
            onDevice: [.result(items([("Coffee", "4.50", nil)]))], cloud: .init(isDefault: true))
        await harness.session.loadDefaults()
        await review(harness.session)
        #expect(harness.session.envelope != nil)
        harness.session.keepOnDevice(run: false)
        #expect(harness.session.envelope == nil)
        #expect(harness.session.route == .onDevice)
        #expect(harness.session.phase == .input)
        #expect(harness.session.cards.isEmpty)
        harness.session.send(harness.session.envelope)
        #expect(harness.session.phase == .input)

        harness.session.route = .cloud
        await review(harness.session)
        harness.session.keepOnDevice(run: true)
        await settle { harness.session.phase == .review }
        #expect(harness.session.cards.map(\.item.name) == ["Coffee"])
        #expect(await harness.onDevice.inputs.map(\.text) == ["Coffee 4.50"])
        #expect(await harness.cloud.inputs.isEmpty)
    }

    @Test func cloudRouteWithoutADataReviewSendsAtOnce() async throws {
        let harness = try harness(
            cloud: .init(reviews: false), cloudOutcomes: [.result(items([("Taxi", "18.00", nil)]))])
        await harness.session.loadDefaults()
        harness.session.route = .cloud
        await review(harness.session, text: "Taxi 18")
        #expect(harness.session.envelope == nil)
        #expect(harness.session.phase == .review)
        #expect(await harness.cloud.inputs.map(\.text) == ["Taxi 18"])
    }

    @Test(arguments: [false, true])
    func rotatedKeyRequiresAnotherReviewBeforeGenerationOrCounting(countFirst: Bool) async throws {
        let routing = CaptureRouting()
        let harness = try harness(routingOverride: routing)
        func configured(_ id: UUID) -> NativeCaptureCloudRoute {
            .init(
                recipient: .init(
                    name: "OpenAI", payer: "OpenAI", provider: .openAI, model: "model",
                    credential: .init(handle: id, suffix: "1234", origin: .pasted, validatedAt: instant)),
                reviewsBeforeSending: true, extractor: ScriptedExtractor(script: harness.cloud), isDefault: true,
                countTokens: { _ in 42 })
        }
        await routing.set(configured(UUID()))
        await harness.session.loadDefaults()
        await review(harness.session)
        let old = try #require(harness.session.envelope)
        let new = configured(UUID())
        await routing.set(new)
        if countFirst { harness.session.countTokens(old) } else { harness.session.send(old) }
        await settle { harness.session.failure == .capture(.cloudCredentialChanged) }
        let fresh = try #require(harness.session.envelope)
        #expect(fresh.recipient == new.recipient)
        #expect(fresh.input == old.input)
        #expect(harness.session.tokenCount == nil)
        #expect(await harness.cloud.inputs.isEmpty)
        harness.session.send(old)
        #expect(harness.session.envelope == fresh)
        harness.session.countTokens(fresh)
        await settle { harness.session.tokenCount == .counted(42) }
        harness.session.send(fresh)
        await settle { harness.session.phase == .review }
        #expect(await harness.cloud.inputs.map(\.text) == ["Coffee 4.50"])
    }

    @Test(arguments: [false, true])
    func unavailableRouteClosesItsReviewBeforeCountingOrSending(countFirst: Bool) async throws {
        let routing = CaptureRouting()
        let harness = try harness(routingOverride: routing)
        await routing.set(
            .init(
                recipient: .init(name: "OpenAI", payer: "User"), reviewsBeforeSending: true,
                extractor: ScriptedExtractor(script: harness.cloud), isDefault: true,
                countTokens: { _ in
                    Issue.record("An unavailable route must not count tokens"); return 42
                }))
        await harness.session.loadDefaults()
        await review(harness.session)
        let shown = try #require(harness.session.envelope)
        await routing.set(nil)
        if countFirst { harness.session.countTokens(shown) } else { harness.session.send(shown) }
        await settle { harness.session.failure == .capture(.cloudCredentialChanged) }
        #expect(harness.session.envelope == nil)
        #expect(harness.session.cloud == nil)
        #expect(harness.session.text == "Coffee 4.50")
        #expect(await harness.cloud.inputs.isEmpty)
        #expect(await harness.onDevice.inputs.isEmpty)
    }

    @Test func tokenCountShowsTheRecipientCount() async throws {
        let harness = try harness(cloud: .init(isDefault: true, count: { $0.text.count * 10 }))
        harness.session.countTokens(harness.session.envelope)
        #expect(harness.session.tokenCount == nil, "No data review is open")
        await harness.session.loadDefaults()
        await review(harness.session, text: "Coffee 4.50")
        #expect(harness.session.canCountTokens)
        harness.session.countTokens(harness.session.envelope)
        #expect(harness.session.tokenCount == .counting)
        await settle { harness.session.tokenCount != .counting }
        #expect(harness.session.tokenCount == .counted(110))
        harness.session.keepOnDevice(run: false)
        #expect(harness.session.tokenCount == nil)
    }

    @Test func failedTokenCountDoesNotBlockSend() async throws {
        let harness = try harness(
            cloud: .init(isDefault: true, count: { _ in throw NativeAIFailure.offline }),
            cloudOutcomes: [.result(items([("Coffee", "4.50", nil)]))])
        await harness.session.loadDefaults()
        await review(harness.session)
        harness.session.countTokens(harness.session.envelope)
        await settle { harness.session.tokenCount != .counting }
        #expect(harness.session.tokenCount == .failed)
        harness.session.send(harness.session.envelope)
        #expect(harness.session.tokenCount == nil)
        await settle { harness.session.phase == .review }
        #expect(await harness.cloud.inputs.count == 1)
    }

    @Test func closingTheDataReviewDropsACountThatIsStillRunning() async throws {
        let gate = CountGate()
        let harness = try harness(cloud: .init(isDefault: true, count: { await gate.count($0) }))
        await harness.session.loadDefaults()
        await review(harness.session)
        harness.session.countTokens(harness.session.envelope)
        await gate.waitUntilHeld()
        #expect(harness.session.tokenCount == .counting)
        harness.session.keepOnDevice(run: false)
        #expect(harness.session.tokenCount == nil)
        await gate.release()
        #expect(await gate.waitUntilReturned(), "The count task is cancelled with the data review")
        #expect(harness.session.tokenCount == nil)
    }

    @Test func emptyInputFailsWithoutAnalysis() async throws {
        let harness = try harness()
        harness.session.text = " \n "
        harness.session.analyze(today: today, locale: locale)
        #expect(harness.session.failure == .capture(.empty))
        #expect(harness.session.phase == .input)
        #expect(await harness.onDevice.inputs.isEmpty)
    }

    @Test(
        "A failed analysis returns to the input with its reason; a cancellation shows none",
        arguments: [
            (
                NativeCaptureFailure.cloudRefused as any Error,
                NativeCaptureSession.Failure?.some(.capture(.cloudRefused))
            ),
            (EntryTestFailure.storage, .some(.capture(.failed))),
            (NativeCaptureFailure.cancelled, nil),
            (CancellationError(), nil),
        ])
    func analysisFailure(error: any Error, expected: NativeCaptureSession.Failure?) async throws {
        let harness = try harness(onDevice: [.failure(error)])
        await harness.session.loadDefaults()
        harness.session.text = "Coffee 4.50"
        harness.session.analyze(today: today, locale: locale)
        await settle { harness.session.phase != .analyzing }
        #expect(harness.session.phase == .input)
        #expect(harness.session.failure == expected)
        #expect(harness.session.cards.isEmpty)
    }

    @Test func failedReanalysisKeepsTheCurrentReview() async throws {
        let harness = try harness(
            onDevice: [.result(items([("Coffee", "4.50", nil)])), .failure(NativeCaptureFailure.failed)])
        await harness.session.loadDefaults()
        await review(harness.session)
        harness.session.analyze(today: today, locale: locale)
        #expect(harness.session.phase == .analyzing)
        await settle { harness.session.phase != .analyzing }
        #expect(harness.session.phase == .review)
        #expect(harness.session.failure == .capture(.failed))
        #expect(harness.session.cards.map(\.item.name) == ["Coffee"])
    }

    @Test func bookThatCannotOpenFailsTheAnalysis() async throws {
        let harness = try harness(onDevice: [.result(items([("Coffee", "4.50", nil)]))])
        await harness.repository.setFailures(acknowledgement: false, read: true)
        await review(harness.session)
        #expect(harness.session.failure == .capture(.failed))
        #expect(harness.session.phase == .input)
        #expect(harness.session.ledger.book == nil)
        #expect(harness.session.cards.isEmpty)
    }

    @Test func unreadableFileFailsTheReading() async throws {
        let harness = try harness(source: .document)
        await harness.session.loadDefaults()
        harness.session.readFile(URL(filePath: "/synthetic/notes.txt"), today: today, locale: locale)
        await settle { harness.session.phase != .reading }
        #expect(harness.session.failure == .capture(.unsupported))
        #expect(harness.session.phase == .input)
        #expect(harness.session.documentName == nil)
        #expect(await harness.onDevice.inputs.isEmpty)
    }

    @Test func cancelStopsTheAnalysisAndSavesNothing() async throws {
        let harness = try harness(onDevice: [.held(items([("Coffee", "4.50", nil)]))])
        await harness.session.loadDefaults()
        harness.session.text = "Coffee 4.50"
        harness.session.analyze(today: today, locale: locale)
        await harness.onDevice.waitUntilHeld()
        #expect(harness.session.busy)
        harness.session.cancel()
        #expect(harness.session.phase == .input)
        #expect(!harness.session.busy)
        await harness.onDevice.release()
        #expect(await harness.onDevice.waitUntilReturned())
        #expect(harness.session.phase == .input)
        #expect(harness.session.cards.isEmpty)
        #expect(harness.session.failure == nil)
        #expect(await harness.repository.book.events.isEmpty)
    }

    @Test func newerAnalysisReplacesAnOlderOneThatIsStillRunning() async throws {
        let harness = try harness(
            onDevice: [.held(items([("Old", "1.00", nil)])), .result(items([("New", "2.00", nil)]))])
        await harness.session.loadDefaults()
        harness.session.text = "Old 1"
        harness.session.analyze(today: today, locale: locale)
        await harness.onDevice.waitUntilHeld()
        harness.session.text = "New 2"
        harness.session.analyze(today: today, locale: locale)
        await settle { harness.session.phase == .review }
        await harness.onDevice.release()
        #expect(await harness.onDevice.waitUntilReturned())
        #expect(harness.session.cards.map(\.item.name) == ["New"])
        #expect(harness.session.failure == nil)
    }

    @Test func editInputReturnsToTheSameTextWithoutCards() async throws {
        let harness = try harness(
            onDevice: [.result(.init(items: items([("Coffee", "4.50", nil)]).items, notUnderstood: ["see you"]))])
        await harness.session.loadDefaults()
        await review(harness.session)
        #expect(harness.session.notUnderstood == ["see you"])
        harness.session.editInput()
        #expect(harness.session.phase == .input)
        #expect(harness.session.text == "Coffee 4.50")
        #expect(harness.session.cards.isEmpty)
        #expect(harness.session.selected.isEmpty)
        #expect(harness.session.notUnderstood.isEmpty)
    }

    @Test func ignoringARepeatedPassageRemovesOneCopy() async throws {
        let harness = try harness(
            onDevice: [
                .result(.init(items: items([("Coffee", "4.50", nil)]).items, notUnderstood: ["see you", "see you"]))
            ])
        await harness.session.loadDefaults()
        await review(harness.session)
        harness.session.ignore("see you")
        #expect(harness.session.notUnderstood == ["see you"])
    }
}

extension NativeCaptureSessionFlowTests {
    @Test func missingOrRemovedAccountKeepsReviewUnselectedUntilThePersonChooses() async throws {
        for removed in [false, true] {
            let harness = try harness(onDevice: [.result(items([("Coffee", "4.50", nil)]))])
            let defaults = try NativeEntryDefaults(
                defaultUnits: removed ? [.init(spaceID: space, id: NativeAccountSetup().unitID)] : [])
            _ = try await harness.defaults.save(defaults, expectedRevision: .initial)
            await review(harness.session)
            #expect(harness.session.unitID == nil)
            #expect(harness.session.selected.isEmpty)
            await harness.session.save(today: today, locale: locale)
            #expect(harness.session.failure == .noAccount)
            #expect(await harness.repository.book.events.isEmpty)
            harness.session.selectUnit(euro.unitID)
            #expect(harness.session.failure == nil)
            #expect(harness.session.selectedReadyCount == 1)
        }
    }

    @Test func reviewEditsChangeOnlyTheChosenCard() async throws {
        let harness = try harness(
            onDevice: [
                .result(
                    .init(
                        items: items([("Coffee", "4.50", "EUR"), ("Taxi", "12.00", nil), ("Gift", nil, nil)]).items,
                        notUnderstood: ["see you", "later"]))
            ])
        await harness.defaults.failRead(true)
        await harness.session.loadDefaults()
        await review(harness.session)
        let session = harness.session
        let coffee = try #require(session.cards.first { $0.item.name == "Coffee" })
        let taxi = try #require(session.cards.first { $0.item.name == "Taxi" })
        #expect(session.unitID == nil)
        #expect(session.selected.isEmpty)
        session.selectUnit(euro.unitID)
        #expect(session.unitID == euro.unitID)
        #expect(session.selected == [coffee.id, taxi.id], "A card without an amount starts unchecked")
        #expect(session.selectedReadyCount == 2)

        session.remove(taxi)
        #expect(session.cards.map(\.item.name) == ["Coffee", "Gift"])
        #expect(session.selected == [coffee.id])
        session.ignore("see you")
        #expect(session.notUnderstood == ["later"])

        session.setCategory(eatingOut, for: coffee)
        #expect(session.cards.first?.category == .init(spaceID: space, id: eatingOut.id))
        #expect(session.cards.first?.categoryName == "Eating out")
        session.setCategory(nil, for: coffee)
        #expect(session.cards.first?.category == nil)
        #expect(session.cards.first?.categoryName == nil)

        session.selectUnit(euro.unitID)
        #expect(session.selected == [coffee.id])
        session.selectUnit(dollar.unitID)
        #expect(session.selected.isEmpty)
        #expect(session.selectedReadyCount == 0)
        let draft = session.formDraft(for: coffee, today: today, locale: locale)
        #expect(draft.amountText.isEmpty)
        #expect(draft.source == .init(spaceID: space, id: dollar.unitID))
        #expect(draft.date == today)
    }

    @Test func saveOutsideTheReviewOrWithoutAnAccountSavesNothing() async throws {
        let harness = try harness(onDevice: [.result(items([("Coffee", "4.50", nil)]))])
        await harness.session.loadDefaults()
        await harness.session.save(today: today, locale: locale)
        #expect(harness.session.failure == nil)
        await review(harness.session)
        harness.session.selectUnit(nil)
        await harness.session.save(today: today, locale: locale)
        #expect(harness.session.failure == .noAccount)
        #expect(harness.session.savedCount == 0)
        #expect(await harness.repository.book.events.isEmpty)
    }

    @Test func cardThatCannotSaveStaysInTheReview() async throws {
        let harness = try harness(onDevice: [.result(items([("Coffee", "4.50", nil), ("Gift", nil, nil)]))])
        await harness.session.loadDefaults()
        await review(harness.session)
        harness.session.selected = Set(harness.session.cards.map(\.id))
        await harness.session.save(today: today, locale: locale)
        #expect(harness.session.savedCount == 1)
        #expect(harness.session.cards.map(\.item.name) == ["Gift"])
        #expect(harness.session.phase == .review)
        let events = await harness.repository.book.events
        #expect(events.count == 1)
    }

    @Test func draftStorageFailureStopsBeforeTheRecord() async throws {
        let harness = try harness(onDevice: [.result(items([("Coffee", "4.50", nil)]))])
        await harness.session.loadDefaults()
        await review(harness.session)
        await harness.drafts.setFailure(true)
        await harness.session.save(today: today, locale: locale)
        #expect(harness.session.failure == .unsaved)
        #expect(harness.session.savedCount == 0)
        #expect(harness.session.reviewed.isEmpty)
        #expect(harness.session.cards.count == 1)
        #expect(await harness.repository.book.events.isEmpty)
    }

    @Test func savedRecordAfterAFailedSaveKeepsItsReviewedDraftAndLocksTheCard() async throws {
        let harness = try harness(onDevice: [.result(items([("Coffee", "4.50", nil)]))])
        await harness.session.loadDefaults()
        await review(harness.session)
        await harness.repository.rejectOriginalSave(true)
        await harness.session.save(today: today, locale: locale)
        #expect(harness.session.failure == .save)
        let coffee = try #require(harness.session.cards.first)
        let reviewed = try #require(harness.session.reviewed[coffee.id])
        harness.session.setCategory(eatingOut, for: coffee)
        #expect(harness.session.cards.first?.categoryName == nil)
        harness.session.selectUnit(euro.unitID)
        #expect(harness.session.unitID == dollar.unitID)
        await harness.repository.rejectOriginalSave(false)
        await harness.session.save(today: today, locale: locale)
        #expect(harness.session.phase == .saved)
        let events = await harness.repository.book.events
        #expect(events.map(\.id) == [reviewed.eventID])
    }

    @Test func imageThatCannotBeKeptIsReportedAndTheRecordIsSaved() async throws {
        for (image, attempts) in [(Data("not an image".utf8), [String]()), (try png(), ["image/jpeg"])] {
            let store = RefusingAttachmentStore()
            let harness = try harness(
                source: .receipt, onDevice: [.result(items([("Cafe Lumen", "16.50", nil)]))], attachments: store)
            await harness.session.loadDefaults()
            harness.session.readImage(image, crop: .full, today: today, locale: locale)
            await settle { harness.session.phase == .review }
            #expect(harness.session.image == image)
            #expect(harness.session.text == "Cafe Lumen\nTotal 16.50")
            #expect(harness.session.canKeepImage)
            harness.session.keepsImage = true
            await harness.session.save(today: today, locale: locale)
            #expect(harness.session.savedCount == 1)
            #expect(harness.session.imageNotKept)
            #expect(await harness.repository.book.events.count == 1)
            #expect(await store.attempts == attempts)
        }
    }

    @Test func receiptWithoutAnAttachmentStoreCannotKeepItsImage() async throws {
        let harness = try harness(source: .receipt, onDevice: [.result(items([("Cafe Lumen", "16.50", nil)]))])
        await harness.session.loadDefaults()
        harness.session.readImage(try png(), crop: .full, today: today, locale: locale)
        await settle { harness.session.phase == .review }
        #expect(harness.session.image != nil)
        #expect(!harness.session.canKeepImage)
    }

    @Test func linkedTripRemovesTheDraftAfterTheSave() async throws {
        let links = TripLinks()
        let harness = try harness(
            onDevice: [.result(items([("Coffee", "4.50", nil), ("Lunch", "12.00", nil)]))],
            linkTrip: { draft in
                await links.record(draft)
                return true
            })
        await harness.session.loadDefaults()
        await review(harness.session)
        await harness.session.save(today: today, locale: locale)
        #expect(harness.session.savedCount == 2)
        #expect(harness.session.savedRecordCount == 2 - harness.session.savedPlanCount)
        #expect(!harness.session.tripLinkPending)
        #expect(harness.session.phase == .saved)
        #expect(await harness.drafts.values.isEmpty)
        let trips = await links.tripIDs
        #expect(trips.count == 2)
        #expect(trips.allSatisfy { $0 != nil && $0 == harness.session.tripID })
    }

    private func png() throws -> Data {
        let context = try #require(
            CGContext(
                data: nil, width: 32, height: 32, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(CGColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 32, height: 32))
        let image = try #require(context.makeImage())
        let output = NSMutableData()
        let destination = try #require(
            CGImageDestinationCreateWithData(output as CFMutableData, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        #expect(CGImageDestinationFinalize(destination))
        return output as Data
    }
}

extension NativeCaptureSessionFlowTests {
    @Test func extractorReportingAChangedCredentialOpensTheDataReviewAgain() async throws {
        let harness = try harness(
            cloud: .init(isDefault: true),
            cloudOutcomes: [.failure(NativeCaptureFailure.cloudCredentialChanged)])
        await harness.session.loadDefaults()
        await review(harness.session)
        let shown = try #require(harness.session.envelope)
        harness.session.send(shown)
        await settle { harness.session.failure == .capture(.cloudCredentialChanged) }
        #expect(harness.session.envelope?.input == shown.input)
        #expect(harness.session.phase == .input)
        #expect(harness.session.tokenCount == nil)
    }

    @Test func countReportingAChangedCredentialOpensTheDataReviewAgain() async throws {
        let harness = try harness(
            cloud: .init(isDefault: true, count: { _ in throw NativeCaptureFailure.cloudCredentialChanged }))
        await harness.session.loadDefaults()
        await review(harness.session)
        let shown = try #require(harness.session.envelope)
        harness.session.countTokens(shown)
        await settle { harness.session.failure == .capture(.cloudCredentialChanged) }
        #expect(harness.session.envelope?.input == shown.input)
        #expect(harness.session.tokenCount == nil)
    }
}
