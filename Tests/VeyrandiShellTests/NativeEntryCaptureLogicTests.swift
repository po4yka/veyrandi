import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiPresentation
@testable import VeyrandiUI

@MainActor
private final class RecognitionGate {
    private let entered = AsyncStream<Void>.makeStream()
    private var held: CheckedContinuation<Void, Never>?
    func hold() async {
        entered.continuation.finish()
        await withCheckedContinuation { held = $0 }
    }
    func waitUntilHeld() async { for await _ in entered.stream {} }
    func release() { held?.resume(); held = nil }
}

private struct HeldRecognizer: NativeCaptureTextRecognizer {
    let gate: RecognitionGate?
    func recognize(imageData: Data, crop: NativeCaptureCrop) async throws -> NativeCaptureDocumentText {
        await gate?.hold()
        if imageData.isEmpty { throw NativeCaptureFailure.unreadable }
        return .init(text: "Cafe Lumen\nTotal 16.50", pageCount: 1)
    }
    func read(fileAt url: URL) -> NativeCaptureDocumentText { .init(text: "", pageCount: 1) }
}

private struct NoTranscriber: NativeCaptureTranscriber {
    func readiness(localeIdentifier: String) -> NativeCaptureVoiceReadiness { .unsupported }
    func install(localeIdentifier: String) {}
    func transcribe(
        localeIdentifier: String, onEvent: @escaping @Sendable (NativeCaptureTranscriptEvent) async -> Void
    ) {}
    func finish() {}
}

@MainActor
@Suite("Entry and capture session logic", .timeLimit(.minutes(1)))
struct NativeEntryCaptureLogicTests {
    private let today: FinancialDate
    private let locale = Locale(identifier: "en_US")
    private let instant = Date(timeIntervalSince1970: 1_790_208_000)

    init() throws { today = try FinancialDate(year: 2026, month: 9, day: 24) }

    private struct Book {
        let ledger: NativeLedgerSession
        let repository: EntryTestRepository
        let drafts: EntryTestDraftStore
    }

    private func book(defaultAccount: Bool = true) async throws -> Book {
        let space = SpaceID()
        let setup = NativeAccountSetup()
        let command = try setup.command(
            .init(name: "Source", type: .bank, opening: Money("500", currency: .eur), date: today),
            spaceID: space, deviceID: UUID(), instant: instant)
        let ledgerBook = try LedgerBook(spaceID: space).applying(command, at: instant).book
        let repository = try EntryTestRepository(ledgerBook), drafts = EntryTestDraftStore()
        let reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: drafts,
            entryDefaultsStore: EntryTestDefaultsStore(
                try .init(defaultUnits: defaultAccount ? [.init(spaceID: space, id: setup.unitID)] : [])),
            reviewStore: reviews, planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID(), now: Date.init)
        await ledger.load()
        return .init(ledger: ledger, repository: repository, drafts: drafts)
    }

    private func capture(
        _ book: Book, source: NativeCaptureSource, gate: RecognitionGate? = nil
    ) async -> NativeCaptureSession {
        let services = NativeCaptureServices(
            onDevice: NativeCaptureRulesExtractor(), recognizer: HeldRecognizer(gate: gate),
            transcriber: NoTranscriber())
        let session = NativeCaptureSession(source: source, ledger: book.ledger, services: services)
        await session.loadDefaults()
        return session
    }

    @Test(arguments: ["Coffee 12 USD", "Coffee 12 EUR", "Coffee 12"])
    func manualCorrectionBeforeAccountSelection(_ text: String) async throws {
        let book = try await book(defaultAccount: false)
        let session = await capture(book, source: .text)
        session.enter(text)
        session.analyze(today: today, locale: locale)
        await until { session.phase != .analyzing }
        #expect(session.unitID == session.units.first?.id, "The only account needs no question")
        session.unitID = nil
        let card = try #require(session.cards.first)
        let entry = NativeEntrySession(ledger: book.ledger)
        await entry.loadDrafts()
        await entry.adopt(session.formDraft(for: card, today: today, locale: locale))
        let unit = try #require(session.units.first)
        let account = ScopedReference<AccountUnit>(spaceID: session.spaceID, id: unit.id)
        await entry.change { $0.source = account }
        let draft = try #require(entry.draft)
        let amount = LocalizedMoneyInput.money(draft.amountText, currency: unit.currency, locale: locale)
        await entry.save(amounts: amount.map { .init(amount: $0) })
        let accepted = await book.repository.book
        if text.hasSuffix("USD") {
            #expect(draft.amountText.isEmpty)
            #expect(entry.failure == .invalidInput)
            #expect(accepted.events.isEmpty)
            #expect(try accepted.balance(for: account, asOf: today).basis == .anchored(Money("500", currency: .eur)))
        } else {
            #expect(entry.saved)
            #expect(accepted.events.count == 1)
            #expect(try accepted.balance(for: account, asOf: today).basis == .anchored(Money("488", currency: .eur)))
        }
    }

    @Test func anUnrecognizedPassageOutlivesTheLastCheckedCard() async throws {
        let book = try await book()
        let session = await capture(book, source: .text)
        session.enter("coffee 4.50; the parking thing")
        session.analyze(today: today, locale: locale)
        await until { session.phase != .analyzing }
        await session.save(today: today, locale: locale)
        #expect(session.phase == .review)
        #expect(session.savedCount == 1)
        #expect(session.cards.isEmpty)
        #expect(session.notUnderstood == ["the parking thing"])
        session.ignore("the parking thing")
        #expect(session.phase == .saved)
        await session.save(today: today, locale: locale)
        #expect(await book.repository.book.events.count == 1)
    }

    @Test(arguments: [NativeCaptureSource.text, .voice])
    func longInputWaitsForAnEditInsteadOfCuttingAnAmount(_ source: NativeCaptureSource) async throws {
        let session = await capture(try await book(), source: source)
        let long = String(repeating: "a", count: 598) + " 12"
        session.enter(long)
        #expect(session.text == long)
        #expect(!session.canAnalyzeText)
        #expect(session.failure == .capture(.tooLong))
        session.analyze(today: today, locale: locale)
        #expect(session.phase == .input)
        #expect(session.failure == .capture(.tooLong))
        session.enter(String(long.dropFirst()))
        #expect(session.canAnalyzeText)
        #expect(session.failure == nil)
        session.analyze(today: today, locale: locale)
        await until { session.phase != .analyzing }
        #expect(session.phase == .review)
        #expect(session.cards.first?.item.amount == (try ExactDecimal("12")))
    }

    @Test("A text recognition that returns after Cancel does not restart the capture")
    func lateRecognitionAfterCancelChangesNothing() async throws {
        let gate = RecognitionGate()
        let session = await capture(try await book(), source: .receipt, gate: gate)
        session.readImage(Data([1]), crop: .full, today: today, locale: locale)
        await gate.waitUntilHeld()
        session.cancel()
        gate.release()
        await Task.yield()
        #expect(session.phase == .input)
        #expect(session.text.isEmpty)
        #expect(session.image == nil)
        #expect(session.cards.isEmpty)
    }

    @Test("Each page of a scan is read")
    func eachPageOfAScanIsRead() async throws {
        let session = await capture(try await book(), source: .receipt)
        session.readImages([Data([1]), Data([2])], today: today, locale: locale)
        await until { session.phase != .reading && session.phase != .analyzing }
        #expect(session.phase == .review)
        #expect(session.pageCount == 2)
        #expect(session.text == "Cafe Lumen\nTotal 16.50\nCafe Lumen\nTotal 16.50")
        #expect(session.image == Data([1]))
    }

    @Test("A scanned page with no text is named")
    func aPageWithNoTextIsNamed() async throws {
        let session = await capture(try await book(), source: .receipt)
        session.readImages([Data(), Data([1])], today: today, locale: locale)
        await until { session.phase != .reading && session.phase != .analyzing }
        #expect(session.cards.count == 1)
        #expect(session.unreadPages == ["Page 1 has no readable text."])
        #expect(session.image == Data([1]), "A page with no text is not the kept image")
        session.readImage(Data([1]), crop: .full, today: today, locale: locale)
        await until { session.phase != .reading && session.phase != .analyzing }
        #expect(session.unreadPages.isEmpty)
    }

    @Test("A card whose save was refused can be saved after the book changed")
    func refusedCardSavesAfterTheBookChanged() async throws {
        let book = try await book()
        let session = await capture(book, source: .text)
        session.text = "Coffee 4.50, lunch 12.00"
        session.analyze(today: today, locale: locale)
        await until { session.phase != .reading && session.phase != .analyzing }
        #expect(session.phase == .review)
        #expect(session.cards.count == 2)
        await book.repository.rejectOriginalSave(true)
        await session.save(today: today, locale: locale)
        #expect(session.failure == .save)
        #expect(book.ledger.pendingReviews.isEmpty, "The refused command is not kept as an unfinished change")
        await book.repository.rejectOriginalSave(false)
        let other = try NativeAccountSetup().command(
            .init(name: "Other", type: .cash, opening: Money("10", currency: .eur), date: today),
            spaceID: book.ledger.spaceID, deviceID: UUID(), instant: instant)
        #expect(
            await book.ledger.commit(
                other, expectedBasis: try #require(book.ledger.financialRead).basis, at: instant))
        await session.save(today: today, locale: locale)
        await session.save(today: today, locale: locale)
        #expect(session.failure == nil)
        #expect(session.savedCount == 2)
        #expect(await book.repository.book.events.count == 2)
        #expect(await book.drafts.values.isEmpty)
        #expect(book.ledger.pendingReviews.isEmpty)
    }

    @Test("A draft that could not be deleted does not stay as the form in progress")
    func failedDraftDeletionRestoresTheSession() async throws {
        let book = try await book()
        let entry = NativeEntrySession(ledger: book.ledger)
        await entry.loadDrafts()
        await entry.start(date: today, locale: locale)
        #expect(await entry.pause())
        await entry.loadDrafts()
        let kept = try #require(entry.retained.first)
        await book.drafts.setFailure(true)
        #expect(await entry.deleteRetained(kept) == false)
        #expect(entry.draft == nil)
        await book.drafts.setFailure(false)
        #expect(await entry.deleteRetained(kept))
        #expect(entry.retained.isEmpty)
    }

    @Test func aPendingAttachmentPreventsAutomaticDiscardBeforeStorageFinishes() async throws {
        let book = try await book()
        let entry = NativeEntrySession(ledger: book.ledger)
        await entry.loadDrafts()
        await entry.start(date: today, locale: locale)
        #expect(await entry.canCloseWithoutConfirmation())
        entry.attachmentsWillChange()
        #expect(await entry.canCloseWithoutConfirmation() == false)
        #expect(await entry.discard())
    }

    @Test("Discarding a new record removes the files that were added to it")
    func discardRemovesTheAttachmentsOfANewRecord() async throws {
        let book = try await book()
        let folder = FileManager.default.temporaryDirectory.appending(path: "veyrandi-entry-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = try SwiftDataAttachmentStore(
            storeURL: folder.appending(path: "attachments.sqlite"), spaceID: book.ledger.spaceID)
        let entry = NativeEntrySession(ledger: book.ledger, attachments: store)
        await entry.loadDrafts()
        await entry.start(date: today, locale: locale)
        let event = try #require(entry.draft).eventID
        #expect(await entry.canCloseWithoutConfirmation())
        _ = try await store.add(try jpeg(), contentType: NativeAttachmentContent.jpeg, to: .event(event), at: instant)
        #expect(await entry.canCloseWithoutConfirmation() == false)
        #expect(try await store.attachments(for: .event(event)).count == 1)
        #expect(await entry.discard())
        #expect(try await store.attachments(for: .event(event)).isEmpty)
    }

    @Test("A grouped field keeps the fractional digits of the input")
    func groupedEntryAmount() throws {
        let english = Locale(identifier: "en_US")
        let russian = Locale(identifier: "ru_RU")
        #expect(LocalizedMoneyInput.grouped("123456789.12", currency: .eur, locale: english) == "123,456,789.12")
        let label = try #require(LocalizedMoneyInput.grouped("123456789,12", currency: .eur, locale: russian))
        #expect(label == "123\u{00A0}456\u{00A0}789,12")
        #expect(
            try LocalizedMoneyInput.parse(label, currency: .eur, locale: russian)
                == Money("123456789.12", currency: .eur))
        #expect(LocalizedMoneyInput.grouped("12.50", currency: .eur, locale: english) == "12.50")
        #expect(LocalizedMoneyInput.grouped("12.501", currency: .eur, locale: english) == nil)
    }

    @Test("An amount that a form fills in reads back in a locale with other group sizes")
    func filledAmountReadsBack() throws {
        let money = try Money("1234567.50", currency: .eur)
        for identifier in ["en_IN", "en_US", "ru_RU", "de_CH"] {
            let locale = Locale(identifier: identifier)
            let text = LocalizedMoneyInput.text(money, locale: locale)
            #expect(try LocalizedMoneyInput.parse(text, currency: .eur, locale: locale) == money, "\(identifier)")
        }
    }

    @Test("An amount search accepts a currency code in any letter case and a symbol with letters")
    func amountSearchMarkers() throws {
        let query = NativeTransactionQuery()
        let locale = Locale(identifier: "en_US")
        #expect(NativeTransactionQuery.isAmountText("10 usd"))
        #expect(query.matchesAmount("10 usd", money: try Money("10", currency: .usd), locale: locale))
        #expect(query.matchesAmount("USD 10", money: try Money("10", currency: .usd), locale: locale))
        #expect(!query.matchesAmount("10 usd", money: try Money("11", currency: .usd), locale: locale))
        #expect(!NativeTransactionQuery.isAmountText("10 kr"))
        #expect(NativeTransactionQuery.isAmountText("10 kr", symbols: ["kr"]))
        #expect(!NativeTransactionQuery.isAmountText("coffee 10", symbols: ["kr"]))
    }

    private func jpeg() throws -> Data {
        let context = try #require(
            CGContext(
                data: nil, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.setFillColor(CGColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
        let image = try #require(context.makeImage())
        let output = NSMutableData()
        let destination = try #require(
            CGImageDestinationCreateWithData(output as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        #expect(CGImageDestinationFinalize(destination))
        return output as Data
    }
}
