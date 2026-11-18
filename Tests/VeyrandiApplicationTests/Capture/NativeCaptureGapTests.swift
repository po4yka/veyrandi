import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private func input(
    _ text: String, _ source: NativeCaptureSource = .text, locale: String = "en_US"
) throws -> NativeCaptureInput {
    try NativeCaptureInput(
        source: source, text: text, today: FinancialDate(year: 2026, month: 9, day: 24), localeIdentifier: locale,
        categoryNames: [])
}

/// Wordings that the capture reader met without a result, and the cut of a long message.
struct NativeCaptureGapTests {
    @Test("A receipt total reads after ИТОГ and after a colon with no space")
    func totalWords() throws {
        for text in ["Кофе 240,50\nЧай 89,00\nИТОГ 329,50", "Coffee 2.40\nTea 0.89\nTotal:3.29"] {
            let item = try #require(NativeCaptureParser.parse(try input(text, .receipt, locale: "ru_RU")).items.first)
            #expect(item.amount != nil, "\(text)")
            #expect(!item.issues.contains(.missingAmount), "\(text)")
        }
        let colon = try input("Coffee 2.40\nTea 0.89\nTotal:3.29", .receipt)
        let total = try #require(NativeCaptureParser.parse(colon).items.first)
        #expect(total.amount == (try ExactDecimal("3.29")))
    }

    @Test("A number after another word and a colon is a code, not an amount", arguments: ["Код:4512", "ref:998877"])
    func codes(text: String) throws {
        #expect(NativeCaptureParser.parse(try input(text)).items.isEmpty)
    }

    @Test("A time is still not an amount")
    func timesStayOut() throws {
        let result = NativeCaptureParser.parse(try input("Lunch at 12:30 for 18"))
        #expect(result.items.map(\.amount) == [try ExactDecimal("18")])
        #expect(result.items.first?.issues.contains(.severalAmounts) == false)
    }

    @Test("An ISO code joined to its number is the currency")
    func joinedCode() throws {
        let item = try #require(NativeCaptureParser.parse(try input("Taxi USD100")).items.first)
        #expect(item.amount == (try ExactDecimal("100")))
        #expect(item.currencyCode == "USD")
        // Three other capital letters before a number are a reference, not an amount.
        #expect(NativeCaptureParser.parse(try input("Order ABC123")).items.isEmpty)
    }

    @Test("An upper-case English word that is also an ISO code is not a currency", arguments: ["ALL 12.00", "TOP 100"])
    func englishWords(text: String) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text)).items.first)
        #expect(item.amount != nil)
        #expect(item.currencyCode == nil)
    }

    @Test("The same word is the currency in its own region")
    func homeCurrency() throws {
        let item = try #require(NativeCaptureParser.parse(try input("ALL 1200", locale: "sq_AL")).items.first)
        #expect(item.currencyCode == "ALL")
    }

    @Test("Pounds of a product are a weight, not an amount")
    func weight() throws {
        let item = try #require(NativeCaptureParser.parse(try input("2 pounds of cheese 5.40")).items.first)
        #expect(item.amount == (try ExactDecimal("5.40")))
        #expect(item.currencyCode == nil)
        let money = try #require(NativeCaptureParser.parse(try input("cheese 2 pounds")).items.first)
        #expect(money.currencyCode == "GBP")
    }

    @Test("Pounds before a product are a weight when the passage has a price")
    func weightWithoutOf() throws {
        func item(_ text: String) throws -> NativeCaptureItem {
            try #require(NativeCaptureParser.parse(try input(text)).items.first)
        }
        let cheese = try item("2 pounds cheese 5.40")
        #expect(cheese.amount == (try ExactDecimal("5.40")))
        #expect(cheese.currencyCode == nil)
        #expect(cheese.issues.isEmpty)
        #expect(try item("3 pound steak $12").amount == (try ExactDecimal("12")))
        // The only number of a passage is its amount.
        let alone = try item("2 pounds cheese")
        #expect(alone.amount == (try ExactDecimal("2")))
        #expect(alone.currencyCode == "GBP")
        // A function word after the unit is not a product, and two such numbers are still two amounts.
        let paid = try item("paid 20 pounds for 2 pounds cheese")
        #expect(paid.amount == (try ExactDecimal("20")))
        #expect(paid.currencyCode == "GBP")
        #expect(try item("20 pounds dinner 5 pounds tip").issues == [.severalAmounts])
        // A bare count is not a price, so the pounds stay an amount.
        #expect(try item("25 pounds taxi for 2 people").issues == [.severalAmounts])
    }

    @Test("A refund is money in", arguments: ["Refund 500 RUB Synthetic Shop", "Возврат 500 RUB Синтетика"])
    func refund(text: String) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text)).items.first)
        #expect(item.kind == .income)
    }

    @Test("A long message is cut at white space, never inside a number")
    func longMessage() throws {
        let words = String(repeating: "word ", count: 119)
        #expect(words.count == 595)
        let request = NativeMessageCaptureRequest(spaceID: nil, text: words + "paid 1500 EUR", receivedAt: Date())
        #expect(request.text.count <= NativeCaptureInput.textLimit)
        #expect(!request.text.hasSuffix("15"), "\(request.text.suffix(12))")
        #expect(request.text.hasSuffix("paid"))
    }

    @Test("A captured amount keeps every fraction digit in the form text")
    func fractionDigits() throws {
        let entry = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: entry.space).applying(entry.setup(), at: entry.instant).book
        let request = NativeMessageCaptureRequest(
            spaceID: entry.space.rawValue, text: "Card payment 1.2345 Synthetic Cafe", receivedAt: entry.instant)
        let drafts = try request.drafts(
            in: book, unit: entry.sourceUnit, today: entry.day, locale: Locale(identifier: "en_US"))
        #expect(drafts.first?.amountText == "1.2345")
    }
}
