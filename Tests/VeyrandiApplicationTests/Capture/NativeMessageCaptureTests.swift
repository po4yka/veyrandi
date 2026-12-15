import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeMessageCaptureTests {
    @Test func aBankMessageBecomesAnUnsavedDraftOnTheDefaultAccount() throws {
        let entry = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: entry.space).applying(entry.setup(), at: entry.instant).book
        let request = NativeMessageCaptureRequest(
            spaceID: entry.space.rawValue, text: "Card payment 12.50 Synthetic Cafe", receivedAt: entry.instant)
        let drafts = try request.drafts(
            in: book, unit: entry.sourceUnit, today: entry.day, locale: Locale(identifier: "en_US"))
        #expect(drafts.count == 1)
        #expect(drafts.first?.amountText == "12.5")
        #expect(drafts.first?.kind == .expense)
        #expect(drafts.first?.source?.id == entry.sourceUnit.id)
        #expect(drafts.first?.prepared == nil)
    }

    @Test func aMessageWithoutAnAmountOrForAnotherBookGivesNoDraft() throws {
        let entry = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: entry.space).applying(entry.setup(), at: entry.instant).book
        let words = NativeMessageCaptureRequest(
            spaceID: entry.space.rawValue, text: "Your card is ready", receivedAt: entry.instant)
        #expect(throws: NativeCaptureFailure.self) {
            try words.drafts(in: book, unit: entry.sourceUnit, today: entry.day, locale: Locale(identifier: "en_US"))
        }
        let other = NativeMessageCaptureRequest(spaceID: UUID(), text: "Paid 5 EUR", receivedAt: entry.instant)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try other.drafts(in: book, unit: entry.sourceUnit, today: entry.day, locale: Locale(identifier: "en_US"))
        }
    }

    @Test func theInboxKeepsAMessageUntilItsDraftsAreSaved() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "messages-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = NativeMessageCaptureStore(directory: url, now: Date.init)
        let request = NativeMessageCaptureRequest(spaceID: UUID(), text: "Paid 5 EUR", receivedAt: Date())
        #expect(try store.add(request))
        #expect(NativeMessageCaptureStore(directory: url, now: Date.init).pending() == [request])
        try store.remove([request])
        #expect(store.pending().isEmpty)
    }

    @Test func aBankNoticeWithoutAPaymentLeavesTheQueueUnchanged() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "messages-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = NativeMessageCaptureStore(directory: url, now: Date.init)
        let payment = NativeMessageCaptureRequest(spaceID: UUID(), text: "Paid 5 EUR", receivedAt: .now)
        #expect(try store.add(payment))
        for message in ["Your card is ready", "  "] {
            let notice = NativeMessageCaptureRequest(spaceID: payment.spaceID, text: message, receivedAt: .now)
            #expect(try !store.add(notice))
        }
        #expect(store.pending() == [payment])
    }

    @Test func aClaimedShareKeepsItsNumberFormatAfterARegionChange() throws {
        let entry = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: entry.space).applying(entry.setup(), at: entry.instant).book
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let store = NativeMessageCaptureStore(directory: url, now: Date.init)
        let request = NativeMessageCaptureRequest(
            spaceID: nil, text: "Paid 1,234 EUR", receivedAt: entry.instant, localeIdentifier: "en_US")
        #expect(try store.add(request))
        let claimed = try #require(try store.claim(request.id, for: entry.space.rawValue))
        #expect(store.pending() == [claimed])
        let locale = Locale(identifier: "ru_RU")
        let drafts = try claimed.drafts(in: book, unit: entry.sourceUnit, today: entry.day, locale: locale)
        #expect(drafts.map(\.amountText) == [1234.formatted(.number.locale(locale))])
        #expect(drafts.first?.amountCurrency == .eur)
    }

    @Test func anUnscopedShareStaysWithItsFirstBook() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "messages-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = NativeMessageCaptureStore(directory: url, now: Date.init)
        let request = NativeMessageCaptureRequest(spaceID: nil, text: "Paid 5 EUR", receivedAt: .now)
        #expect(try store.add(request))
        let space = UUID()
        #expect(try store.claim(request.id, for: space)?.spaceID == space)
        let reopened = NativeMessageCaptureStore(directory: url, now: Date.init)
        #expect(try reopened.claim(request.id, for: UUID()) == nil)
        #expect(try reopened.claim(request.id, for: space)?.id == request.id)
    }

    @Test(arguments: ["$123.45", "1 234.56", "1\u{202F}234.56"])
    func aShareBoundaryNeverCreatesASmallerAmount(_ amount: String) {
        for keptCharacters in 1..<amount.count {
            let padding = String(repeating: "x", count: NativeCaptureInput.textLimit - keptCharacters - 1)
            let request = NativeMessageCaptureRequest(spaceID: nil, text: padding + " " + amount, receivedAt: .now)
            #expect(!request.holdsAmount)
        }
    }

    @Test func sharingRequiresEveryItemBeforePreparingTheMessage() {
        #expect(NativeMessageCaptureRequest.sharedText([]) == nil)
        #expect(NativeMessageCaptureRequest.sharedText(["Paid 5 EUR", nil]) == nil)
        #expect(NativeMessageCaptureRequest.sharedText([nil, "Paid 5 EUR"]) == nil)
        #expect(NativeMessageCaptureRequest.sharedText([" Paid 5 EUR", "Lunch "]) == "Paid 5 EUR\nLunch")
    }

    @Test func submissionDistinguishesStorageFailureAndShortenedInput() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = NativeMessageCaptureStore(directory: directory, now: Date.init)
        let payment = "Paid 5 EUR"
        let padding = String(repeating: " ", count: NativeCaptureInput.textLimit)
        func submit(_ text: String) -> NativeMessageCaptureStore.Submission {
            NativeMessageCaptureStore.submit(text, spaceID: nil, receivedAt: Date(), to: store)
        }
        #expect(NativeMessageCaptureStore.submit(payment, spaceID: nil, receivedAt: Date(), to: nil) == .unavailable)
        try Data().write(to: directory)
        #expect(submit(payment) == .unavailable)
        try FileManager.default.removeItem(at: directory)
        #expect(submit("Hello") == .noAmount(shortened: false))
        #expect(submit("Hello" + padding + payment) == .noAmount(shortened: true))
        #expect(submit(payment + padding + "End") == .saved(shortened: true))
        #expect(store.pending().count == 1)
    }

    @Test func aTextWithNoAmountHoldsNothingToKeep() {
        let now = Date(timeIntervalSince1970: 1_790_000_000)
        #expect(NativeMessageCaptureRequest(spaceID: nil, text: "coffee 4.50", receivedAt: now).holdsAmount)
        #expect(!NativeMessageCaptureRequest(spaceID: nil, text: "hello", receivedAt: now).holdsAmount)
        #expect(
            !NativeMessageCaptureRequest(spaceID: nil, text: "https://example.com/page", receivedAt: now).holdsAmount)
    }
}
