import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeAnalyticsLedger {
    let fixture: NativeEntryFixture
    let food: VeyrandiCore.Category
    let travel: VeyrandiCore.Category
    var book: LedgerBook

    init() throws {
        fixture = try NativeEntryFixture()
        let metadata = fixture.source.metadata
        food = try .init(metadata: metadata, name: "Food", color: .housing)
        travel = try .init(metadata: metadata, name: "Travel", color: .housing)
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        book = try book.applying(
            fixture.command("categories", [.category(food), .category(travel)]), at: fixture.instant
        ).book
        self.book = book
    }

    mutating func expense(
        _ amount: String, on date: FinancialDate, category: VeyrandiCore.Category,
        currency: Currency = .eur, kind: NativeEntryKind = .expense, unit: AccountUnit? = nil,
        origin: LedgerEventOrigin? = nil
    ) throws {
        var draft = NativeEntryDraft(spaceID: fixture.space, date: date, kind: kind)
        draft.origin = origin
        draft.source = .init(spaceID: fixture.space, id: (unit ?? fixture.sourceUnit).id)
        if kind == .expense { draft.category = .init(spaceID: fixture.space, id: category.id) }
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money(amount, currency: currency)), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant)
        book = try book.applying(prepared.command, at: fixture.instant).book
    }

    func input(
        _ range: NativeAnalyticsRange, today: FinancialDate, currency: Currency = .eur,
        filter: NativeAnalyticsFilter = .init(), includesImported: Bool = true, containing date: FinancialDate? = nil
    ) throws -> NativeAnalyticsInput {
        try .init(
            read: fixture.read(book),
            scope: .init(range: range, containing: date ?? today, firstWeekday: 1), today: today,
            reportingCurrency: currency, filter: filter, includesImported: includesImported)
    }

    mutating func refund(_ amount: String, on date: FinancialDate, category: VeyrandiCore.Category) throws {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let money = try Money(amount, currency: .eur)
        let component = try EventComponent(metadata: metadata, purpose: .refund, amount: money)
        let reference = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: fixture.sourceUnit, amount: money)
        let split = try ClassificationSplit(
            metadata: metadata, component: reference, amount: money,
            category: .init(spaceID: fixture.space, id: category.id))
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: date, recordedAt: fixture.instant),
            content: .init(components: [component], movements: [movement], classifications: [split]))
        book = try book.applying(fixture.command("refund", [.event(event)]), at: fixture.instant).book
    }
}
