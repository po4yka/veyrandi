import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private struct ReviewFixture {
    let entry: NativeEntryFixture
    let book: LedgerBook
    let eatingOut: VeyrandiCore.Category

    init() throws {
        entry = try NativeEntryFixture()
        eatingOut = try VeyrandiCore.Category(metadata: entry.source.metadata, name: "Eating out", color: .housing)
        let cash = try LedgerBook(spaceID: entry.space).applying(entry.setup(), at: entry.instant).book
        book = try cash.applying(entry.command("category", [.category(eatingOut)]), at: entry.instant).book
    }

    func cards(_ text: String) throws -> [NativeCaptureCard] {
        let input = try NativeCaptureInput(
            source: .text, text: text, today: entry.day, localeIdentifier: "en_US", categoryNames: ["Eating out"])
        return NativeCaptureReview.cards(NativeCaptureParser.parse(input), book: book)
    }
}

struct NativeCaptureReviewTests {
    @Test func aRepeatingCardNeverPostsFromTheReviewButTheFormKeepsItsAmount() throws {
        let fixture = try ReviewFixture()
        let unit = fixture.entry.sourceUnit
        let card = try #require(try fixture.cards("rent 700 every month").first)
        #expect(NativeCaptureReview.issues(card, unit: unit) == [.repeats])
        #expect(NativeCaptureReview.money(card, unit: unit) == nil)
        #expect(NativeCaptureReview.initialSelection([card], unit: unit).isEmpty)
        let form = NativeCaptureReview.formDraft(
            card, spaceID: fixture.entry.space, unit: unit, today: fixture.entry.day,
            locale: Locale(identifier: "en_US"))
        #expect(form.amountText == "700")
        #expect(form.note == "rent")
        let summary = NativeCaptureReview.summary(
            [card], selected: [], unit: unit, hidden: false, notUnderstood: 0)
        #expect(summary.noun == .item)
    }

    @Test(arguments: [(24, 4), (27, 7), (28, 1)])
    func aWeeklyPlanRepeatsOnTheWeekdayOfItsDate(day: Int, weekday: Int) throws {
        let fixture = try ReviewFixture()
        var card = try #require(try fixture.cards("gym 35 every week").first)
        card.item.date = try FinancialDate(year: 2026, month: 9, day: day)
        #expect(NativeCaptureReview.canPlan(card))
        let planned = NativeCaptureReview.planned(card, today: fixture.entry.day)
        #expect(NativeCaptureReview.issues(planned, unit: fixture.entry.sourceUnit).isEmpty)
        let input = try NativeCaptureReview.plan(
            planned, unit: fixture.entry.sourceUnit, timeZoneIdentifier: "Europe/Berlin")
        #expect(input.schedule == .weekly(every: 1, weekdays: [weekday]), "Thursday 4, Sunday 7, Monday 1")
        #expect(input.repeats)
        #expect(input.name == "gym")
    }

    @Test func anIncomeOrAnUnplannedCardMakesNoPlan() throws {
        let fixture = try ReviewFixture()
        var income = try #require(try fixture.cards("salary 3000 every month").first)
        income.item.kind = .income
        #expect(!NativeCaptureReview.canPlan(income))
        let once = try #require(try fixture.cards("coffee 4.50").first)
        #expect(!NativeCaptureReview.canPlan(once))
        #expect(throws: DomainValidationError.self) {
            try NativeCaptureReview.plan(once, unit: fixture.entry.sourceUnit, timeZoneIdentifier: "UTC")
        }
    }

    @Test func aFutureDatedCardStartsUncheckedAndCanStillBeSaved() throws {
        let fixture = try ReviewFixture()
        let unit = fixture.entry.sourceUnit
        let card = try #require(try fixture.cards("taxi 9 tomorrow").first)
        #expect(NativeCaptureReview.initialSelection([card], unit: unit).isEmpty)
        #expect(NativeCaptureReview.money(card, unit: unit) != nil)
    }

    @Test func checkedCardsPrepareOrdinaryExpensesInTheAccount() throws {
        let fixture = try ReviewFixture()
        let cards = try fixture.cards("coffee 4.50 eating out, lunch 12 eating out")
        #expect(cards.map(\.categoryName) == ["Eating out", "Eating out"])
        let selected = NativeCaptureReview.initialSelection(cards, unit: fixture.entry.sourceUnit)
        #expect(selected == Set(cards.map(\.id)))
        let (draft, amounts) = try NativeCaptureReview.draft(
            cards[0], unit: fixture.entry.sourceUnit, today: fixture.entry.day, locale: Locale(identifier: "en_US"))
        #expect(draft.note == "coffee eating out")
        #expect(draft.amountText == "4.50")
        #expect(amounts.amount == (try Money("4.50", currency: .eur)))
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: amounts, read: fixture.entry.read(fixture.book), deviceID: fixture.entry.device,
            instant: fixture.entry.instant)
        let accepted = try fixture.book.applying(prepared.command, at: fixture.entry.instant).book
        #expect(
            try accepted.balance(for: #require(draft.source), asOf: fixture.entry.day).basis
                == .anchored(Money("495.50", currency: .eur)))
    }

    @Test func otherCurrencyCannotSaveFromTheReview() throws {
        let fixture = try ReviewFixture()
        let card = try #require(try fixture.cards("taxi $12").first)
        #expect(NativeCaptureReview.issues(card, unit: fixture.entry.sourceUnit) == [.otherCurrency])
        #expect(NativeCaptureReview.money(card, unit: fixture.entry.sourceUnit) == nil)
        #expect(NativeCaptureReview.initialSelection([card], unit: fixture.entry.sourceUnit).isEmpty)
    }

    @Test func excessPrecisionCannotSaveAndSaysWhy() throws {
        let fixture = try ReviewFixture()
        let card = try #require(try fixture.cards("fuel 1.2345").first)
        #expect(NativeCaptureReview.money(card, unit: fixture.entry.sourceUnit) == nil)
        #expect(NativeCaptureReview.issues(card, unit: fixture.entry.sourceUnit) == [.invalidAmount])
    }

    @Test(arguments: ["en_US", "en_IN", "de_DE", "ru_RU", "ar_EG"])
    func formDraftAmountReadsBackInTheLocaleOfTheForm(identifier: String) throws {
        let fixture = try ReviewFixture()
        let card = try #require(try fixture.cards("rent 1234567 every month").first)
        let form = NativeCaptureReview.formDraft(
            card, spaceID: fixture.entry.space, unit: fixture.entry.sourceUnit, today: fixture.entry.day,
            locale: Locale(identifier: identifier))
        let read = try NativeLocalizedDecimalInput.parse(
            form.amountText, maximumFractionDigits: 2, localeIdentifier: identifier)
        #expect(read == (try ExactDecimal("1234567")))
    }

    @Test func formDraftKeepsAnotherCurrencyOutOfTheAmount() throws {
        let fixture = try ReviewFixture()
        let card = try #require(try fixture.cards("taxi $12").first)
        let draft = NativeCaptureReview.formDraft(
            card, spaceID: fixture.entry.space, unit: fixture.entry.sourceUnit, today: fixture.entry.day,
            locale: Locale(identifier: "en_US"))
        #expect(draft.amountText.isEmpty)
        #expect(draft.note == "taxi · 12 USD")
    }

    @Test func summaryNamesUpToThreeItemsWithTheSharedCategory() throws {
        let fixture = try ReviewFixture()
        let cards = try fixture.cards("coffee 4.50 eating out, lunch 12 eating out")
        let unit = fixture.entry.sourceUnit
        let all = Set(cards.map(\.id))
        let summary = NativeCaptureReview.summary(cards, selected: all, unit: unit, hidden: false, notUnderstood: 1)
        #expect(summary.count == 2 && summary.noun == .expense && summary.remaining == 0)
        #expect(summary.entries.map(\.amount) == [try Money("4.50", currency: .eur), try Money("12", currency: .eur)])
        #expect(summary.categoryName == "Eating out")
        #expect(summary.notUnderstood == 1)
        let hidden = NativeCaptureReview.summary(cards, selected: all, unit: unit, hidden: true, notUnderstood: 0)
        #expect(hidden.categoryName == nil)
        #expect(hidden.entries.allSatisfy { $0.amount == nil })
        let unchecked = NativeCaptureReview.summary(
            cards, selected: [cards[1].id], unit: unit, hidden: false, notUnderstood: 0)
        #expect(unchecked.noun == .item && unchecked.categoryName == nil)
        #expect(unchecked.count == 2)
        #expect(unchecked.entries.map { $0.amount == nil } == [true, false])
    }

    @Test func summaryOfManyItemsCountsWithoutAmounts() throws {
        let fixture = try ReviewFixture()
        let cards = try fixture.cards("coffee 4, taxi 9, salary 100, tea 2, bus 3")
        let summary = NativeCaptureReview.summary(
            cards, selected: Set(cards.map(\.id)), unit: fixture.entry.sourceUnit, hidden: false, notUnderstood: 0)
        #expect(summary.count == 5 && summary.noun == .item && summary.remaining == 3)
        #expect(summary.entries.map(\.name) == ["coffee", "taxi"])
        #expect(summary.entries.allSatisfy { $0.amount == nil })
        #expect(summary.categoryName == nil)
    }

    @Test func incomeSummaryHasNoChip() throws {
        let fixture = try ReviewFixture()
        let cards = try fixture.cards("salary 2400")
        let summary = NativeCaptureReview.summary(
            cards, selected: Set(cards.map(\.id)), unit: fixture.entry.sourceUnit, hidden: false, notUnderstood: 0)
        #expect(summary.noun == .income && summary.categoryName == nil)
        let unchecked = NativeCaptureReview.summary(
            cards, selected: [], unit: fixture.entry.sourceUnit, hidden: false, notUnderstood: 0)
        #expect(unchecked.noun == .item && unchecked.categoryName == nil)
        #expect(unchecked.entries.isEmpty)
    }

    @Test func envelopeSendsOnlyTheTextAndKeepsTheRest() throws {
        let input = try NativeCaptureInput(
            source: .voice, text: "coffee 4.50", today: try FinancialDate(year: 2026, month: 9, day: 24),
            localeIdentifier: "en_US", categoryNames: ["Eating out"])
        let envelope = NativeCaptureEnvelope(
            input: input, recipient: .init(name: "Example", payer: "Your API account"))
        #expect(envelope.payload == "coffee 4.50")
        #expect(envelope.sent == [.transcript(characters: 11), .categoryNames(count: 1)])
        #expect(envelope.kept == [.audio, .accounts, .balances, .otherRecords, .location])
        #expect(abs(envelope.sentShare - 2.0 / 7.0) < 0.000_1)
    }

    @Test func aKnownNameProposesTheCategoryOfItsLatestRecord() throws {
        let fixture = try ReviewFixture()
        var card = try #require(try fixture.cards("LIDL 12").first)
        #expect(card.category == nil)
        card.category = .init(spaceID: fixture.entry.space, id: fixture.eatingOut.id)
        let (draft, amounts) = try NativeCaptureReview.draft(
            card, unit: fixture.entry.sourceUnit, today: fixture.entry.day, locale: Locale(identifier: "en_US"))
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: amounts, read: fixture.entry.read(fixture.book), deviceID: fixture.entry.device,
            instant: fixture.entry.instant)
        let saved = try fixture.book.applying(prepared.command, at: fixture.entry.instant).book
        func proposed(_ text: String) throws -> NativeCaptureCard? {
            let input = try NativeCaptureInput(
                source: .text, text: text, today: fixture.entry.day, localeIdentifier: "en_US")
            return NativeCaptureReview.cards(NativeCaptureParser.parse(input), book: saved).first
        }
        #expect(try proposed("lidl 30")?.category?.id == fixture.eatingOut.id)
        #expect(try proposed("lidl 30")?.categoryName == "Eating out")
        #expect(try proposed("bakery 30")?.category == nil)
    }
}
