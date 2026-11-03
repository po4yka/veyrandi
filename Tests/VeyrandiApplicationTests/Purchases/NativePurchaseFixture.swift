import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// A EUR book with the categories Shopping and Eating out and the payees Store and Cafe. Each expense is written by
/// hand, so every expected value comes from the amounts in the test.
struct NativePurchaseFixture {
    let entry: NativeEntryFixture
    let shopping: VeyrandiCore.Category
    let eatingOut: VeyrandiCore.Category
    let salary: VeyrandiCore.Category
    let store: Counterparty
    let cafe: Counterparty
    var space: SpaceID { entry.space }

    init() throws {
        entry = try NativeEntryFixture()
        let metadata = try RecordMetadata(spaceID: entry.space, createdAt: entry.instant)
        shopping = try VeyrandiCore.Category(metadata: metadata, name: "Shopping")
        eatingOut = try VeyrandiCore.Category(metadata: metadata, name: "Eating out")
        salary = try VeyrandiCore.Category(metadata: metadata, name: "Salary", applicability: .income)
        store = try Counterparty(metadata: metadata, name: "Store")
        cafe = try Counterparty(metadata: metadata, name: "Cafe")
    }

    struct Row {
        var amount: String
        var day: FinancialDate
        var category: VeyrandiCore.Category?
        var payee: Counterparty?
        var hour: Int?
        var purpose = ComponentPurpose.expense
    }

    func day(_ month: Int, _ day: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: month, day: day) }
    func money(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }

    /// The book with the accounts and catalog, then one event for each row. Returns the book and the event ids.
    func book(_ rows: [Row]) throws -> (book: LedgerBook, events: [EntityID<LedgerEvent>]) {
        var book = try LedgerBook(spaceID: space).applying(entry.setup(), at: entry.instant).book
        book = try book.applying(
            entry.command(
                "catalog",
                [
                    .category(shopping), .category(eatingOut), .category(salary), .counterparty(store),
                    .counterparty(cafe),
                ]), at: entry.instant
        ).book
        var events: [LedgerEvent] = []
        for row in rows { events.append(try event(row)) }
        if !events.isEmpty {
            book = try book.applying(entry.command("rows", events.map { .event($0) }), at: entry.instant).book
        }
        return (book, events.map(\.id))
    }

    func event(_ row: Row) throws -> LedgerEvent {
        let metadata = try RecordMetadata(spaceID: space, createdAt: entry.instant)
        let money = try self.money(row.amount)
        let component = try EventComponent(
            metadata: metadata, purpose: row.purpose, amount: money,
            counterparty: row.payee.map { .init(spaceID: space, id: $0.id) })
        let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: entry.sourceUnit,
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

    /// An instant in Europe/Berlin.
    func berlin(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        return try #require(calendar.date(from: .init(year: 2026, month: month, day: day, hour: hour, minute: minute)))
    }
}
