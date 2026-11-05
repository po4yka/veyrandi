import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private struct DecisionFixture {
    let entry: NativeEntryFixture
    let locale = Locale(identifier: "en_US")
    var book: LedgerBook

    init() throws {
        entry = try NativeEntryFixture()
        book = try LedgerBook(spaceID: entry.space).applying(entry.setup(), at: entry.instant).book
    }

    func cards(_ text: String, source: NativeCaptureSource = .text) throws -> [NativeCaptureCard] {
        let input = try NativeCaptureInput(
            source: source, text: text, today: entry.day, localeIdentifier: "en_US")
        return NativeCaptureReview.cards(NativeCaptureParser.parse(input), book: book)
    }

    /// Saves the first card of the text through the entry path, as Save selected does.
    @discardableResult
    mutating func save(_ text: String) throws -> EntityID<LedgerEvent> {
        let card = try #require(try cards(text).first)
        var (draft, amounts) = try NativeCaptureReview.draft(
            card, unit: entry.sourceUnit, today: entry.day, locale: locale)
        draft.prepared = try NativeEntryPreparation.prepare(
            draft, amounts: amounts, read: entry.read(book), deviceID: entry.device, instant: entry.instant)
        let prepared = try #require(draft.prepared)
        book = try book.applying(prepared.command, at: entry.instant).book
        return draft.eventID
    }
}

struct NativeCaptureDuplicateTests {
    @Test func aRecordWithTheSameDateAmountAndNameIsAPossibleDuplicate() throws {
        var fixture = try DecisionFixture()
        try fixture.save("coffee 4.50")
        let cards = try fixture.cards("Coffee 4.5, lunch 12")
        let found = NativeCaptureReview.duplicates(cards, unit: fixture.entry.sourceUnit, book: fixture.book)
        #expect(found.count == 1)
        let duplicate = try #require(found[cards[0].id])
        #expect(duplicate.name == "coffee")
        #expect(duplicate.date == fixture.entry.day)
        #expect(duplicate.amount == (try Money("4.50", currency: fixture.entry.sourceUnit.currency)))
        #expect(!duplicate.isEarlierDraft)
    }

    @Test(arguments: ["coffee 4.60", "tea 4.50", "coffee 4.50 yesterday", "salary coffee 4.50"])
    func anotherAmountNameDateOrKindIsNotADuplicate(text: String) throws {
        var fixture = try DecisionFixture()
        try fixture.save("coffee 4.50")
        let cards = try fixture.cards(text)
        #expect(NativeCaptureReview.duplicates(cards, unit: fixture.entry.sourceUnit, book: fixture.book).isEmpty)
    }

    @Test func aRecordInTrashIsNotADuplicate() throws {
        var fixture = try DecisionFixture()
        let saved = try fixture.save("coffee 4.50")
        let trash = try NativeRecordActions.trash(
            [.init(spaceID: fixture.entry.space, id: saved)], book: fixture.book, deviceID: fixture.entry.device,
            operationID: UUID(), at: fixture.entry.instant)
        fixture.book = try fixture.book.applying(trash, at: fixture.entry.instant).book
        let cards = try fixture.cards("coffee 4.50")
        #expect(NativeCaptureReview.duplicates(cards, unit: fixture.entry.sourceUnit, book: fixture.book).isEmpty)
    }

    @Test func aRepeatedItemInOneTextNamesTheEarlierDraft() throws {
        let fixture = try DecisionFixture()
        let cards = try fixture.cards("coffee 4.50, coffee 4.50")
        let found = NativeCaptureReview.duplicates(cards, unit: fixture.entry.sourceUnit, book: fixture.book)
        #expect(found[cards[0].id] == nil)
        #expect(found[cards[1].id]?.isEarlierDraft == true)
    }

    @Test func aCardWithoutANameIsNeverADuplicate() throws {
        var fixture = try DecisionFixture()
        try fixture.save("4.50")
        let cards = try fixture.cards("4.50")
        #expect(NativeCaptureReview.duplicates(cards, unit: fixture.entry.sourceUnit, book: fixture.book).isEmpty)
    }
}

struct NativeCaptureInvoiceTests {
    @Test func theRecordedAnswerDatesTheCardTodayAndClearsTheQuestion() throws {
        let fixture = try DecisionFixture()
        let text = "City utilities\nInvoice\nDue date 15.10.2026\nTotal due 80.00 EUR"
        let card = try #require(try fixture.cards(text, source: .document).first)
        let unit = fixture.entry.sourceUnit
        #expect(NativeCaptureReview.issues(card, unit: unit).contains(.invoice))
        #expect(NativeCaptureReview.issues(card, unit: unit).contains(.futureDate))
        #expect(NativeCaptureReview.initialSelection([card], unit: unit).isEmpty)
        let recorded = NativeCaptureReview.recorded(card, today: fixture.entry.day)
        #expect(recorded.item.date == fixture.entry.day)
        #expect(NativeCaptureReview.issues(recorded, unit: unit).isEmpty)
        #expect(NativeCaptureReview.initialSelection([recorded], unit: unit) == [card.id])
        #expect(NativeCaptureReview.money(recorded, unit: unit) == (try Money("80.00", currency: unit.currency)))
    }
}

struct NativeCaptureMethodStateTests {
    private typealias State = NativeCaptureMethodState

    @Test func everyAIMethodFollowsOneState() {
        for source in NativeCaptureSource.allCases {
            #expect(State.resolve(source, analysisOff: true, microphoneDenied: false, voice: .ready) == .analysisOff)
        }
        #expect(State.resolve(.voice, analysisOff: false, microphoneDenied: true, voice: .ready) == .microphoneOff)
        #expect(
            State.resolve(.voice, analysisOff: false, microphoneDenied: false, voice: .unsupported)
                == .speechUnavailable)
        #expect(
            State.resolve(.voice, analysisOff: false, microphoneDenied: false, voice: .needsDownload) == .available)
        #expect(State.resolve(.text, analysisOff: false, microphoneDenied: true, voice: .unsupported) == .available)
        #expect(State.resolve(.receipt, analysisOff: false, microphoneDenied: true, voice: .unsupported) == .available)
    }
}
