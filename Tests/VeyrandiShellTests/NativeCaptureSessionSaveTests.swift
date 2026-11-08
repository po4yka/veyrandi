import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiUI

/// Reads every image as the same receipt, so the parser finds one total.
private struct ReceiptRecognizer: NativeCaptureTextRecognizer {
    func recognize(imageData: Data, crop: NativeCaptureCrop) -> NativeCaptureDocumentText {
        .init(text: "Cafe Lumen\nTotal 16.50", pageCount: 1)
    }
    func read(fileAt url: URL) -> NativeCaptureDocumentText { .init(text: "", pageCount: 1) }
}

private struct SilentTranscriber: NativeCaptureTranscriber {
    func readiness(localeIdentifier: String) -> NativeCaptureVoiceReadiness { .unsupported }
    func install(localeIdentifier: String) {}
    func transcribe(
        localeIdentifier: String, onEvent: @escaping @Sendable (NativeCaptureTranscriptEvent) async -> Void
    ) {}
    func finish() {}
}

/// Save selected on a real ledger session: kept images, pending trip links, and a failed save.
@MainActor
struct NativeCaptureSessionSaveTests {
    private let today: FinancialDate
    private let locale = Locale(identifier: "en_US")

    init() throws { today = try FinancialDate(year: 2026, month: 9, day: 24) }

    private struct Harness {
        let session: NativeCaptureSession
        let repository: EntryTestRepository
        let drafts: EntryTestDraftStore
        let attachments: SwiftDataAttachmentStore
        let folder: URL
    }

    private func harness(
        source: NativeCaptureSource = .text, linkTrip: Bool? = nil
    ) async throws -> Harness {
        let space = SpaceID(), instant = Date(timeIntervalSince1970: 1_790_208_000)
        let setup = NativeAccountSetup()
        let command = try setup.command(
            .init(name: "Source", type: .bank, opening: Money("500", currency: .eur), date: today),
            spaceID: space, deviceID: UUID(), instant: instant)
        let book = try LedgerBook(spaceID: space).applying(command, at: instant).book
        let repository = try EntryTestRepository(book), drafts = EntryTestDraftStore()
        let reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: drafts,
            entryDefaultsStore: EntryTestDefaultsStore(
                try .init(defaultUnits: [.init(spaceID: space, id: setup.unitID)])),
            reviewStore: reviews, planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID())
        await ledger.load()
        let folder = FileManager.default.temporaryDirectory.appending(path: "veyrandi-capture-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let attachments = try SwiftDataAttachmentStore(
            storeURL: folder.appending(path: "attachments.sqlite"), spaceID: space)
        let services = NativeCaptureServices(
            onDevice: NativeCaptureRulesExtractor(), recognizer: ReceiptRecognizer(), transcriber: SilentTranscriber())
        let session = NativeCaptureSession(
            source: source, ledger: ledger, services: services, attachments: attachments,
            tripID: linkTrip == nil ? nil : UUID(),
            linkTrip: linkTrip.map { result in { _, _ in result } })
        await session.loadDefaults()
        return .init(session: session, repository: repository, drafts: drafts, attachments: attachments, folder: folder)
    }

    /// Reads the receipt image, or analyzes two typed expenses, and waits for the cards.
    private func review(_ session: NativeCaptureSession, cards: Int) async throws {
        if session.source == .receipt {
            session.readImage(try png(), crop: .full, today: today, locale: locale)
        } else {
            session.text = "Coffee 4.50, lunch 12.00"
            session.analyze(today: today, locale: locale)
        }
        for _ in 0..<200 where session.phase != .review { try await Task.sleep(for: .milliseconds(10)) }
        #expect(session.phase == .review)
        #expect(session.cards.count == cards)
    }

    @Test func keptReceiptImageIsAttachedToTheSavedRecord() async throws {
        let harness = try await harness(source: .receipt)
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        try await review(harness.session, cards: 1)
        #expect(harness.session.canKeepImage)
        harness.session.keepsImage = true
        // A receipt without a date starts unchecked; the person checks it.
        harness.session.selected = Set(harness.session.cards.map(\.id))
        await harness.session.save(today: today, locale: locale)
        #expect(harness.session.savedCount == 1)
        #expect(!harness.session.imageNotKept)
        let events = await harness.repository.book.events
        #expect(events.count == 1)
        for event in events {
            let kept = try await harness.attachments.attachments(for: .event(event.id))
            #expect(kept.map(\.contentType) == ["image/jpeg"])
        }
    }

    @Test func recordWithAFailedTripLinkIsSavedAndItsDraftStays() async throws {
        let harness = try await harness(linkTrip: false)
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        try await review(harness.session, cards: 2)
        await harness.session.save(today: today, locale: locale)
        #expect(harness.session.savedCount == 2)
        #expect(harness.session.tripLinkPending)
        #expect(await harness.repository.book.events.count == 2)
        #expect(await harness.drafts.values.count == 2)
    }

    @Test func failedSaveStopsAtTheCardAndKeepsTheRestForAnotherTry() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        try await review(harness.session, cards: 2)
        await harness.repository.rejectOriginalSave(true)
        await harness.session.save(today: today, locale: locale)
        #expect(harness.session.failure == .save)
        #expect(harness.session.savedCount == 0)
        #expect(harness.session.cards.count == 2)
        #expect(await harness.drafts.values.count == 1, "The failed card keeps its reviewed draft")
        await harness.repository.rejectOriginalSave(false)
        await harness.session.save(today: today, locale: locale)
        #expect(harness.session.savedCount == 2)
        #expect(await harness.repository.book.events.count == 2)
    }

    private func png() throws -> Data {
        let context = try #require(
            CGContext(
                data: nil, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(CGColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: 64, height: 64))
        let image = try #require(context.makeImage())
        let output = NSMutableData()
        let destination = try #require(
            CGImageDestinationCreateWithData(output as CFMutableData, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        #expect(CGImageDestinationFinalize(destination))
        return output as Data
    }
}
