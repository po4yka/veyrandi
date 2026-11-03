import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native life tools: shopping estimate and checkout, weekend spending, business CSV")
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
        // The ledger accepted the command, but the person saw no outcome.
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
        // The reversal never trashed the expense, or Trash restored it: the ledger still holds an effective expense.
        #expect(throws: NativeShoppingCheckoutFlow.InputError.alreadyRecorded) {
            try NativeShoppingCheckoutFlow.check(input, list: life.shoppingLists[0], book: recorded, today: today)
        }
        // Without the effective expense the list is open again.
        try NativeShoppingCheckoutFlow.check(input, list: life.shoppingLists[0], book: book, today: today)
    }

    @Test("Two businesses share one record's claim cap; an over-cap or missing source is a gap with no totals")
    func businessClaimCapAndGaps() throws {
        let (book, events) = try fixture.book([
            .init(amount: "100.00", day: try fixture.day(9, 26), category: fixture.shopping),
            .init(amount: "50.00", day: try fixture.day(10, 5), category: fixture.shopping),
        ])
        let today = try fixture.day(9, 30)
        let expense = try #require(book.events.first { $0.id == events[0] })
        let first = NativeBusinessAllocation(
            event: expense.id, component: expense.components[0].id, purpose: .expense,
            amount: try fixture.money("100.00"))
        let alpha = NativeBusiness(name: "Alpha", currency: .eur, allocations: [first])
        var beta = NativeBusiness(name: "Beta", currency: .eur)
        let second = NativeBusinessAllocation(
            event: expense.id, component: expense.components[0].id, purpose: .expense,
            amount: try fixture.money("0.01"))
        #expect(throws: NativeBusinessRecords.AllocationError.exceedsRecord) {
            try NativeBusinessRecords.check(second, business: beta, in: .init(businesses: [alpha, beta]), book: book)
        }
        // Two saves on stale books can still store an over-claim: both businesses show a gap and no totals.
        beta.allocations = [second]
        let life = NativeLifeBook(businesses: [alpha, beta])
        let read = NativeBusinessRecords.read(alpha, in: life, book: book, today: today)
        #expect(read.rows.isEmpty)
        #expect(read.gaps == [first.id: .exceedsCoverage])
        #expect(
            NativeBusinessRecords.read(beta, in: life, book: book, today: today).gaps == [second.id: .exceedsCoverage])
        #expect(try NativeBusinessRecords.summary(alpha, in: life, book: book, today: today) == nil)
        #expect(NativeBusinessCSVEncoder.rowCount(alpha, in: life, book: book, today: today) == 0)

        let gone = NativeBusinessAllocation(
            event: expense.id, component: .init(), purpose: .expense, amount: try fixture.money("1.00"))
        let wrongPurpose = NativeBusinessAllocation(
            event: expense.id, component: expense.components[0].id, purpose: .income,
            amount: try fixture.money("1.00"))
        let missing = NativeBusiness(name: "Gamma", currency: .eur, allocations: [gone, wrongPurpose])
        let missingRead = NativeBusinessRecords.read(
            missing, in: .init(businesses: [missing]), book: book, today: today)
        #expect(missingRead.gaps == [gone.id: .sourceUnavailable, wrongPurpose.id: .sourceUnavailable])
        #expect(missingRead.kinds == [.sourceUnavailable])

        let later = try #require(book.events.first { $0.id == events[1] })
        let future = NativeBusinessAllocation(
            event: later.id, component: later.components[0].id, purpose: .expense,
            amount: try fixture.money("50.00"))
        let delta = NativeBusiness(name: "Delta", currency: .eur, allocations: [future])
        let own = NativeLifeBook(businesses: [delta])
        let before = NativeBusinessRecords.read(delta, in: own, book: book, today: today)
        #expect(before.rows.isEmpty && before.gaps.isEmpty)
        #expect(
            try NativeBusinessRecords.summary(delta, in: own, book: book, today: today)?.expenses
                == Money(.zero, currency: .eur))
        let after = NativeBusinessRecords.read(delta, in: own, book: book, today: try fixture.day(10, 5))
        #expect(after.rows.map(\.allocation.id) == [future.id])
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
    }

    @Test("Business CSV: quoted cells, neutralized formula text, exact amounts, CRLF, and the summary")
    func businessCSV() throws {
        let (book, events) = try fixture.book([
            .init(amount: "120.50", day: try fixture.day(9, 26), payee: fixture.store, purpose: .income),
            .init(amount: "30.00", day: try fixture.day(9, 27), category: fixture.shopping),
        ])
        let income = try #require(book.events.first { $0.id == events[0] })
        let expense = try #require(book.events.first { $0.id == events[1] })
        let client = NativeBusinessClient(name: "@Client \"A\"")
        var business = NativeBusiness(name: "Studio", currency: .eur, clients: [client])
        let paid = NativeBusinessAllocation(
            event: income.id, component: income.components[0].id, client: client.id, purpose: .income,
            amount: try fixture.money("120.50"), classification: .taxable, label: "=HYPERLINK(\"x\")")
        try NativeBusinessRecords.check(paid, business: business, in: .init(), book: book)
        business.allocations.append(paid)
        let cost = NativeBusinessAllocation(
            event: expense.id, component: expense.components[0].id, purpose: .expense,
            amount: try fixture.money("30.01"), label: "Line\nbreak")
        #expect(throws: NativeBusinessRecords.AllocationError.exceedsRecord) {
            try NativeBusinessRecords.check(cost, business: business, in: .init(), book: book)
        }
        var fitting = cost
        fitting.amount = try fixture.money("30.00")
        #expect(throws: NativeBusinessRecords.AllocationError.chooseRecord) {
            var wrong = fitting
            wrong.purpose = .income
            try NativeBusinessRecords.check(wrong, business: business, in: .init(), book: book)
        }
        try NativeBusinessRecords.check(fitting, business: business, in: .init(), book: book)
        business.allocations.append(fitting)
        let life = NativeLifeBook(businesses: [business])
        let today = try fixture.day(9, 30)
        let text = try #require(
            String(
                data: NativeBusinessCSVEncoder.encode(business, in: life, book: book, today: today), encoding: .utf8))
        #expect(
            text == "\"Date\",\"Record\",\"Client\",\"Type\",\"Allocated EUR\",\"Classification\",\"Label\"\r\n"
                + "\"2026-09-26\",\"[text] Store\",\"[text] @Client \"\"A\"\"\",\"income\",\"120.5\",\"taxable\","
                + "\"[text] =HYPERLINK(\"\"x\"\")\"\r\n"
                + "\"2026-09-27\",\"\",\"\",\"expense\",\"30\",\"unclassified\",\"[text] Line\nbreak\"\r\n")
        for cell in text.split(separator: "\r\n").flatMap({ $0.split(separator: ",") }) {
            #expect(!["=", "+", "@", "-"].contains(cell.dropFirst().first.map(String.init) ?? ""))
        }
        #expect(NativeBusinessCSVEncoder.rowCount(business, in: life, book: book, today: today) == 2)
        let summary = try #require(try NativeBusinessRecords.summary(business, in: life, book: book, today: today))
        #expect(summary.income == (try fixture.money("120.50")))
        #expect(summary.expenses == (try fixture.money("30.00")))
        #expect(summary.profit == (try fixture.money("90.50")))
    }
}
