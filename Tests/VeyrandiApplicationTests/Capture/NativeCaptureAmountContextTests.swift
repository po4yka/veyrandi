import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private func today() throws -> FinancialDate { try FinancialDate(year: 2026, month: 9, day: 24) }

private func parse(
    _ text: String, _ source: NativeCaptureSource = .text, locale: String = "en_US"
) throws -> NativeCaptureResult {
    NativeCaptureParser.parse(
        try NativeCaptureInput(source: source, text: text, today: today(), localeIdentifier: locale))
}

/// Numbers next to the amount of a bank message: a card mask, a year, a balance, a date.
struct NativeCaptureAmountContextTests {
    @Test func aCardMaskIsNotPartOfTheAmount() throws {
        let item = try #require(try parse("Card *1234 500.00 RUB").items.first)
        #expect(item.amount == (try ExactDecimal("500.00")))
        #expect(item.currencyCode == "RUB")
        #expect(item.issues.isEmpty)
    }

    @Test func aNumberOfFourDigitsDoesNotJoinTheNextGroup() throws {
        let item = try #require(try parse("in 2026 500 rub").items.first)
        #expect(item.amount == nil)
        #expect(item.issues == [.severalAmounts])
        let grouped = try #require(try parse("rent 12 345 RUB", locale: "ru_RU").items.first)
        #expect(grouped.amount == (try ExactDecimal("12345")))
    }

    @Test func aMonthFirstDateWithACommaStaysOneDate() throws {
        let result = try parse("You made a $25.00 transaction with AMAZON on Nov 17, 2025 at 3:45 PM")
        #expect(result.items.count == 1)
        let item = try #require(result.items.first)
        #expect(item.amount == (try ExactDecimal("25.00")))
        #expect(item.currencyCode == "USD")
        #expect(item.date == (try FinancialDate(year: 2025, month: 11, day: 17)))
        #expect(item.issues.isEmpty)
    }

    @Test func aBalanceAfterTheAmountIsNotASecondRecord() throws {
        let result = try parse("Покупка 500 RUB, баланс 12 345 RUB", locale: "ru_RU")
        #expect(result.items.map(\.amount) == [try ExactDecimal("500")])
        let english = try parse("Purchase 20.00 USD; available balance 380.00 USD")
        #expect(english.items.map(\.amount) == [try ExactDecimal("20.00")])
    }

    @Test func aBalanceAfterAFullStopLeavesThePurchase() throws {
        let result = try parse("Покупка 500 RUB. Баланс 12 345 RUB", locale: "ru_RU")
        #expect(result.items.map(\.amount) == [try ExactDecimal("500")])
        #expect(result.items.first?.issues == [])
        let paid = try #require(try parse("paid 5000 off card balance").items.first)
        #expect(paid.amount == (try ExactDecimal("5000")))
    }

    @Test func aCommaBeforeAnAmountThatLooksLikeAYearStillSplits() throws {
        let result = try parse("500 кофе, 2000 такси", locale: "ru_RU")
        #expect(result.items.map(\.amount) == [try ExactDecimal("500"), try ExactDecimal("2000")])
    }

    @Test func anAmountAfterAMonthNameIsNotAYear() throws {
        let item = try #require(try parse("такси 12 мая 1500", locale: "ru_RU").items.first)
        #expect(item.date == (try today()))
        #expect(item.issues == [.severalAmounts])
    }

    @Test func aMonthAgoIsNotARepeat() throws {
        let item = try #require(try parse("paid rent 900 a month ago").items.first)
        #expect(item.repeatRule == nil)
        #expect(item.amount == (try ExactDecimal("900")))
    }

    @Test func aStatementRowKeepsItsPlusSignAndARowWithABalanceColumnAsksForTheAmount() throws {
        let text = """
            2026-09-01 ACME PAYROLL +2,500.00
            2026-09-02 Bakery 6.80
            2026-09-03 Cafe 12.50 392.80
            """
        let result = try parse(text, .document)
        #expect(result.items.map(\.kind) == [.income, .expense, .expense])
        #expect(result.items.map(\.amount) == [try ExactDecimal("2500.00"), try ExactDecimal("6.80"), nil])
        #expect(result.items.last?.issues == [.severalAmounts])
    }

    @Test func aMessageDraftTakesTheDayOnWhichTheMessageCame() throws {
        let entry = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: entry.space).applying(entry.setup(), at: entry.instant).book
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let received = try #require(calendar.date(from: .init(year: 2026, month: 9, day: 22, hour: 12)))
        let request = NativeMessageCaptureRequest(
            spaceID: entry.space.rawValue, text: "Card payment 12.50 Synthetic Cafe", receivedAt: received)
        let drafts = try request.drafts(
            in: book, unit: entry.sourceUnit, today: entry.day, locale: Locale(identifier: "en_US"),
            calendar: calendar)
        #expect(drafts.first?.date == (try FinancialDate(year: 2026, month: 9, day: 22)))
    }
}
