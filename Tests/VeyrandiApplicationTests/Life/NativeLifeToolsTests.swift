import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native life tools: shopping estimate and checkout, weekend spending")
struct NativeLifeToolsTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func item(
        _ price: String?, quantity: String = "1", discount: String? = nil, tax: String? = nil, inBasket: Bool = true
    ) throws -> NativeShoppingItem {
        try NativeShoppingItem(
            name: "Synthetic item", quantity: ExactDecimal(quantity), unitPrice: price.map { try fixture.money($0) },
            discount: discount.map { try fixture.money($0) }, taxPercent: tax.map { try ExactDecimal($0) },
            inBasket: inBasket)
    }

    private func list(_ items: [NativeShoppingItem]) -> NativeShoppingList {
        NativeShoppingList(name: "Weekly shop", currency: .eur, items: items, createdAt: fixture.entry.instant)
    }

    @Test("2 x 10.00 less 2.00 with 10% tax is 19.80; items out of the basket do not count")
    func estimate() throws {
        let estimate = try NativeShoppingEstimate(
            list([try item("10.00", quantity: "2", discount: "2.00", tax: "10"), try item("5.00", inBasket: false)]))
        #expect(estimate.total == (try fixture.money("19.80")))
        #expect(estimate.unknownPrices.isEmpty)
    }

    @Test("The line preview calculates tax on the discounted quantity before rounding")
    func linePreview() throws {
        let entry = try item("10", quantity: "2", discount: "2", tax: "10", inBasket: false)
        let preview = try #require(try NativeShoppingEstimate.preview(entry))
        #expect(try preview.beforeTax == fixture.money("18"))
        #expect(try preview.tax == fixture.money("1.80"))
        #expect(try preview.total == fixture.money("19.80"))
        let fractional = try item("0.01", quantity: "0.5", tax: "10")
        let rounded = try #require(try NativeShoppingEstimate.preview(fractional))
        #expect(try rounded.total == fixture.money("0.01"))
        #expect(rounded.tax == nil)
        let uneven = try item("0.05", quantity: "1.5", tax: "20")
        let singleTotal = try #require(try NativeShoppingEstimate.preview(uneven))
        #expect(try singleTotal.total == fixture.money("0.09"))
        #expect(singleTotal.tax == nil)
        #expect(try NativeShoppingEstimate.preview(item(nil)) == nil)
        #expect(try NativeShoppingEstimate.preview(item("1", discount: "2")) == nil)
    }

    @Test("An unknown price is a gap; a zero price is known")
    func unknownAndZeroPrices() throws {
        let unknown = try item(nil)
        let estimate = try NativeShoppingEstimate(list([try item("3.333", quantity: "3"), unknown, try item("0")]))
        #expect(estimate.total == nil)
        #expect(estimate.unknownPrices == [unknown.id])
        #expect(estimate.knownSubtotal == (try fixture.money("10.00")))
        let zero = try NativeShoppingEstimate(list([try item("0")]))
        #expect(zero.total == (try fixture.money("0")))
        #expect(try NativeShoppingEstimate.discountExceedsLine(try item("1.00", discount: "1.01")))
    }

    @Test("A retry after an unknown outcome finds the recorded event and adds no second expense")
    func checkoutIsIdempotent() throws {
        let shopping = fixture.shopping
        let (book, _) = try fixture.book([])
        var life = NativeLifeBook(shoppingLists: [list([try item("10.00", quantity: "2")])])
        let listID = life.shoppingLists[0].id
        let today = try fixture.day(9, 30)
        let checkout = NativeShoppingCheckout(
            amount: try fixture.money("19.80"), unit: fixture.entry.sourceUnit.id, date: today,
            estimate: try fixture.money("20.00"), createdAt: fixture.entry.instant)
        try life.beginCheckout(checkout, listID: listID)
        try life.validate()
        let pending = try #require(life.shoppingLists[0].pendingCheckout)
        #expect(NativeShoppingCheckoutFlow.resolution(of: pending, in: book) == .notRecorded)
        let command = try NativeShoppingCheckoutFlow.command(
            for: pending, list: life.shoppingLists[0], category: shopping.id, book: book,
            stamp: (fixture.entry.device, today))
        #expect(command.identity.operationID == pending.operationID)
        let earlier = try NativeShoppingCheckoutFlow.command(
            for: pending, list: life.shoppingLists[0], category: shopping.id, book: book,
            stamp: (fixture.entry.device, try today.adding(days: -1)))
        #expect(earlier.identity == command.identity)
        let recorded = try book.applying(command, at: fixture.entry.instant).book
        #expect(NativeShoppingCheckoutFlow.resolution(of: pending, in: recorded) == .recorded)
        let again = (try? recorded.applying(command, at: fixture.entry.instant).book) ?? recorded
        #expect(again.events.filter { $0.id == pending.eventID }.count == 1)
        let event = try #require(again.events.first { $0.id == pending.eventID })
        #expect(event.content.annotations.note == "Weekly shop")
        #expect(event.content.movements.map(\.amount) == [try fixture.money("-19.80")])
        #expect(event.content.classifications.map(\.category?.id) == [shopping.id])
        try life.completeCheckout(listID: listID)
        try life.validate()
        #expect(life.shoppingLists[0].pendingCheckout == nil)
        #expect(life.shoppingLists[0].recordedCheckout?.estimate == (try fixture.money("20.00")))
        #expect(throws: NativeShoppingCheckoutFlow.InputError.alreadyRecorded) {
            try NativeShoppingCheckoutFlow.check(
                .init(amount: try fixture.money("1.00"), unit: fixture.entry.sourceUnit.id, date: today),
                list: life.shoppingLists[0], book: again, today: today)
        }
    }

    @Test("A future date, an account in another currency, and a reversal")
    func checkoutRulesAndReversal() throws {
        let (book, _) = try fixture.book([])
        let today = try fixture.day(9, 30)
        let open = list([])
        #expect(throws: NativeShoppingCheckoutFlow.InputError.futureDate) {
            try NativeShoppingCheckoutFlow.check(
                .init(
                    amount: try fixture.money("1.00"), unit: fixture.entry.sourceUnit.id, date: try fixture.day(10, 1)),
                list: open, book: book, today: today)
        }
        #expect(throws: NativeShoppingCheckoutFlow.InputError.account) {
            try NativeShoppingCheckoutFlow.check(
                .init(amount: try Money("1.00", currency: .usd), unit: fixture.entry.sourceUnit.id, date: today),
                list: open, book: book, today: today)
        }
        var life = NativeLifeBook(shoppingLists: [open])
        let checkout = NativeShoppingCheckout(
            amount: try fixture.money("5.00"), unit: fixture.entry.sourceUnit.id, date: today,
            createdAt: fixture.entry.instant)
        try life.beginCheckout(checkout, listID: open.id)
        try life.completeCheckout(listID: open.id)
        #expect(throws: DomainValidationError.self) {
            try life.reverseCheckout(checkout.id, listID: open.id, reason: "  ", at: fixture.entry.instant)
        }
        try life.reverseCheckout(checkout.id, listID: open.id, reason: " Duplicate entry ", at: fixture.entry.instant)
        try life.validate()
        let reversed = NativeShoppingCheckout.State.reversed(reason: "Duplicate entry", at: fixture.entry.instant)
        #expect(life.shoppingLists[0].checkouts[0].state == reversed)
        #expect(life.shoppingLists[0].recordedCheckout == nil)
        try NativeShoppingCheckoutFlow.check(
            .init(amount: try fixture.money("1.00"), unit: fixture.entry.sourceUnit.id, date: today),
            list: life.shoppingLists[0], book: book, today: today)
    }

    @Test("A reversed checkout whose expense is active again, for example restored from Trash, blocks a new checkout")
    func restoredReversalBlocksCheckout() throws {
        let shopping = fixture.shopping
        let (book, _) = try fixture.book([])
        let today = try fixture.day(9, 30)
        var life = NativeLifeBook(shoppingLists: [list([])])
        let listID = life.shoppingLists[0].id
        let checkout = NativeShoppingCheckout(
            amount: try fixture.money("5.00"), unit: fixture.entry.sourceUnit.id, date: today,
            createdAt: fixture.entry.instant)
        try life.beginCheckout(checkout, listID: listID)
        let command = try NativeShoppingCheckoutFlow.command(
            for: try #require(life.shoppingLists[0].pendingCheckout), list: life.shoppingLists[0],
            category: shopping.id, book: book, stamp: (fixture.entry.device, today))
        let recorded = try book.applying(command, at: fixture.entry.instant).book
        try life.completeCheckout(listID: listID)
        try life.reverseCheckout(checkout.id, listID: listID, reason: "Duplicate entry", at: fixture.entry.instant)
        let input = NativeShoppingCheckoutFlow.Input(
            amount: try fixture.money("1.00"), unit: fixture.entry.sourceUnit.id, date: today)
        #expect(throws: NativeShoppingCheckoutFlow.InputError.alreadyRecorded) {
            try NativeShoppingCheckoutFlow.check(input, list: life.shoppingLists[0], book: recorded, today: today)
        }
        try NativeShoppingCheckoutFlow.check(input, list: life.shoppingLists[0], book: book, today: today)
    }

    @Test("A Saturday to Sunday window reads the expense in its dates and category: 32.00 of 50.00 leaves 18.00")
    func weekendSpending() throws {
        let saturday = try fixture.day(9, 26)
        let sunday = try fixture.day(9, 27)
        let (book, _) = try fixture.book([
            .init(amount: "20.00", day: saturday, category: fixture.shopping),
            .init(amount: "12.00", day: sunday, category: fixture.shopping),
            .init(amount: "5.00", day: saturday, category: fixture.eatingOut),
            .init(amount: "7.00", day: try fixture.day(9, 28), category: fixture.shopping),
            .init(amount: "100.00", day: sunday, category: fixture.salary, purpose: .income),
        ])
        let read = try fixture.entry.read(book)
        let dates = try FinancialDateRange(start: saturday, end: sunday)
        let window = NativeWeekendWindow(
            name: "Weekend", dates: dates, budget: try fixture.money("50.00"), category: fixture.shopping.id)
        let spending = try #require(
            try NativeWeekendSpending.read(window, read: read, today: try fixture.day(10, 1), currency: .eur))
        #expect(spending.recorded == (try fixture.money("32.00")))
        #expect(spending.remaining == (try fixture.money("18.00")))
        let any = NativeWeekendWindow(name: "Any", dates: dates)
        let all = try #require(try NativeWeekendSpending.read(any, read: read, today: saturday, currency: .eur))
        #expect(all.recorded == (try fixture.money("25.00")))
        #expect(all.remaining == nil)
        let later = try #require(
            try NativeWeekendSpending.read(any, read: read, today: try fixture.day(9, 25), currency: .eur))
        #expect(later.recorded == (try fixture.money("0")))

        let (refunded, _) = try fixture.book([
            .init(amount: "80.00", day: saturday, category: fixture.shopping),
            .init(amount: "30.00", day: sunday, category: fixture.shopping, purpose: .refund),
        ])
        let budget = NativeWeekendWindow(
            name: "Weekend", dates: dates, budget: try fixture.money("100.00"), category: fixture.shopping.id)
        let net = try #require(
            try NativeWeekendSpending.read(
                budget, read: fixture.entry.read(refunded), today: try fixture.day(10, 1), currency: .eur))
        #expect(net.recorded == (try fixture.money("50.00")))
        #expect(net.remaining == (try fixture.money("50.00")))
    }
}
