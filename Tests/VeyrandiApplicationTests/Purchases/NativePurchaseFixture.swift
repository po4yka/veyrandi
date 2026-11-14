import Foundation
import Testing
import VeyrandiCore

/// A EUR book with the categories Shopping, its subcategory Clothes, and Eating out, the payees Store and Cafe, and USD
/// and GBP units on the second account. Each expense is written by hand, so every expected value comes from the amounts
/// in the test.
struct NativePurchaseFixture {
    let entry: NativeEntryFixture
    let shopping: VeyrandiCore.Category
    let clothes: VeyrandiCore.Category
    let eatingOut: VeyrandiCore.Category
    let salary: VeyrandiCore.Category
    let store: Counterparty
    let cafe: Counterparty
    let dollarUnit: AccountUnit
    let pound: Currency
    let poundUnit: AccountUnit
    var space: SpaceID { entry.space }

    init() throws {
        entry = try NativeEntryFixture()
        let metadata = try RecordMetadata(spaceID: entry.space, createdAt: entry.instant)
        shopping = try VeyrandiCore.Category(metadata: metadata, name: "Shopping", color: .housing)
        clothes = try VeyrandiCore.Category(
            metadata: metadata, name: "Clothes", parent: .init(spaceID: entry.space, id: shopping.id), color: .housing)
        eatingOut = try VeyrandiCore.Category(metadata: metadata, name: "Eating out", color: .housing)
        salary = try VeyrandiCore.Category(metadata: metadata, name: "Salary", applicability: .income, color: .housing)
        store = try Counterparty(metadata: metadata, name: "Store")
        cafe = try Counterparty(metadata: metadata, name: "Cafe")
        dollarUnit = try AccountUnit(metadata: metadata, account: entry.destinationUnit.account, currency: .usd)
        pound = try Currency(code: "GBP")
        poundUnit = try AccountUnit(metadata: metadata, account: entry.destinationUnit.account, currency: pound)
    }

    struct Row {
        var amount: String
        var day: FinancialDate
        var category: VeyrandiCore.Category?
        var payee: Counterparty?
        var hour: Int?
        var purpose = ComponentPurpose.expense
        var currency = Currency.eur
        var state = LifecycleState.active
    }

    func day(_ month: Int, _ day: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: month, day: day) }
    func money(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }

    /// The account unit of a row in `currency`.
    func unit(_ currency: Currency) -> AccountUnit {
        switch currency {
        case .usd: dollarUnit
        case pound: poundUnit
        default: entry.sourceUnit
        }
    }

    /// A manual rate from `source` to `destination` on `day`.
    func rate(
        _ source: Currency, _ destination: Currency, _ rate: String, on day: FinancialDate
    ) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: .init(source: source, destination: destination), rate: ExactDecimal(rate),
            provenance: .init(source: "Manual", date: day, manualOverride: true))
    }

    /// The book with the accounts and catalog, then one event for each row and the `extra` events. Returns the book and
    /// the event ids.
    func book(_ rows: [Row], extra: [LedgerEvent] = []) throws -> (book: LedgerBook, events: [EntityID<LedgerEvent>]) {
        var book = try LedgerBook(spaceID: space).applying(entry.setup(), at: entry.instant).book
        book = try book.applying(
            entry.command(
                "catalog",
                [
                    .unit(dollarUnit), .unit(poundUnit), .category(shopping), .category(clothes), .category(eatingOut),
                    .category(salary),
                    .counterparty(store), .counterparty(cafe),
                ]), at: entry.instant
        ).book
        var events: [LedgerEvent] = []
        for row in rows { events.append(try event(row)) }
        events += extra
        if !events.isEmpty {
            book = try book.applying(entry.command("rows", events.map { .event($0) }), at: entry.instant).book
        }
        return (book, events.map(\.id))
    }

    func event(_ row: Row) throws -> LedgerEvent {
        let metadata = try RecordMetadata(spaceID: space, createdAt: entry.instant, state: row.state)
        let money = try Money(row.amount, currency: row.currency)
        let component = try EventComponent(
            metadata: metadata, purpose: row.purpose, amount: money,
            counterparty: row.payee.map { .init(spaceID: space, id: $0.id) })
        let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: unit(row.currency),
            amount: [.income, .refund].contains(row.purpose) ? money : money.negated())
        let split = try row.category.map {
            try ClassificationSplit(
                metadata: metadata, component: reference, amount: money, category: .init(spaceID: space, id: $0.id))
        }
        let local = try row.hour.map {
            try CapturedLocalEvent(date: row.day, time: LocalTime(hour: $0, minute: 15), timeZoneIdentifier: "UTC")
        }
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: row.day, event: local, recordedAt: entry.instant),
            content: .init(components: [component], movements: [movement], classifications: split.map { [$0] } ?? []))
    }

    /// One EUR expense part of `first + second`, split into `first` of `one` and `second` of `other`.
    func splitExpense(
        _ first: String, of one: VeyrandiCore.Category, _ second: String, of other: VeyrandiCore.Category,
        day: FinancialDate
    ) throws -> LedgerEvent {
        let metadata = try RecordMetadata(spaceID: space, createdAt: entry.instant)
        let total = try money(first).adding(money(second))
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: total)
        let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: entry.sourceUnit, amount: total.negated())
        let splits = try [(first, one), (second, other)].map { amount, category in
            try ClassificationSplit(
                metadata: metadata, component: reference, amount: money(amount),
                category: .init(spaceID: space, id: category.id))
        }
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, event: nil, recordedAt: entry.instant),
            content: .init(components: [component], movements: [movement], classifications: splits))
    }

    /// One EUR expense record with two expense parts, each in `category`.
    func twoParts(
        _ first: String, _ second: String, day: FinancialDate, category: VeyrandiCore.Category
    ) throws -> LedgerEvent {
        let metadata = try RecordMetadata(spaceID: space, createdAt: entry.instant)
        var components: [EventComponent] = []
        var movements: [AccountMovement] = []
        var splits: [ClassificationSplit] = []
        for amount in [first, second] {
            let money = try self.money(amount)
            let component = try EventComponent(metadata: metadata, purpose: .expense, amount: money)
            let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
            components.append(component)
            movements.append(
                try AccountMovement(
                    metadata: metadata, component: reference, unit: entry.sourceUnit, amount: money.negated()))
            splits.append(
                try ClassificationSplit(
                    metadata: metadata, component: reference, amount: money,
                    category: .init(spaceID: space, id: category.id)))
        }
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day, recordedAt: entry.instant),
            content: .init(components: components, movements: movements, classifications: splits))
    }

    /// An instant in Europe/Berlin.
    func berlin(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        return try #require(calendar.date(from: .init(year: 2026, month: month, day: day, hour: hour, minute: minute)))
    }
}
