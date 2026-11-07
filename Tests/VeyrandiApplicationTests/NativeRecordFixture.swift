import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// The entry fixture with catalog entries and one-part records. Source starts at 500 and destination at 100.
struct NativeRecordFixture {
    let base: NativeEntryFixture
    let food: VeyrandiCore.Category
    let home: VeyrandiCore.Category
    let salary: VeyrandiCore.Category
    let trips: VeyrandiCore.Tag
    let work: VeyrandiCore.Tag

    var space: SpaceID { base.space }
    var device: UUID { base.device }
    var day: FinancialDate { base.day }
    var later: Date { base.instant.addingTimeInterval(10) }
    var metadata: RecordMetadata { get throws { try .init(spaceID: space, createdAt: base.instant) } }

    init() throws {
        let base = try NativeEntryFixture()
        self.base = base
        let metadata = try RecordMetadata(spaceID: base.space, createdAt: base.instant)
        food = try .init(metadata: metadata, name: "Food", applicability: .expense, color: .housing)
        home = try .init(metadata: metadata, name: "Home", applicability: .expense, color: .housing)
        salary = try .init(metadata: metadata, name: "Salary", applicability: .income, color: .housing)
        trips = try .init(metadata: metadata, name: "Trips")
        work = try .init(metadata: metadata, name: "Work")
    }

    func reference(_ category: VeyrandiCore.Category) -> ScopedReference<VeyrandiCore.Category> {
        .init(spaceID: space, id: category.id)
    }
    func reference(_ tag: VeyrandiCore.Tag) -> ScopedReference<VeyrandiCore.Tag> { .init(spaceID: space, id: tag.id) }
    func reference(_ event: LedgerEvent) -> ScopedReference<LedgerEvent> { .init(spaceID: space, id: event.id) }

    func event(
        _ purpose: ComponentPurpose, _ amount: String, unit: AccountUnit? = nil, category: VeyrandiCore.Category? = nil,
        on day: FinancialDate? = nil
    ) throws -> LedgerEvent {
        let metadata = try metadata
        let component = try EventComponent(metadata: metadata, purpose: purpose, amount: Money(amount, currency: .eur))
        let part = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let inflow = [ComponentPurpose.income, .refund, .depositReturn].contains(purpose)
        let movement = try AccountMovement(
            metadata: metadata, component: part, unit: unit ?? base.sourceUnit,
            amount: inflow ? component.amount : component.amount.negated())
        let splits =
            try category.map {
                [
                    try ClassificationSplit(
                        metadata: metadata, component: part, amount: component.amount, category: reference($0))
                ]
            } ?? []
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: day ?? base.day, recordedAt: base.instant),
            content: .init(components: [component], movements: [movement], classifications: splits))
    }

    /// A book with both accounts, the catalog and `events`.
    func book(_ events: [LedgerEvent] = [], places: [Place] = []) throws -> LedgerBook {
        let catalog: [LedgerCommandOperation] =
            [.category(food), .category(home), .category(salary), .tag(trips), .tag(work)] + places.map { .place($0) }
        return try LedgerBook(spaceID: space)
            .applying(base.setup(), at: base.instant).book
            .applying(base.command("catalog", catalog), at: base.instant).book
            .applying(base.command("events", events.map { .event($0) }, detailed: true), at: base.instant).book
    }

    func balance(_ unit: AccountUnit, in book: LedgerBook) throws -> Money? {
        let basis = try book.balance(for: .init(spaceID: space, id: unit.id), asOf: day.adding(days: 30)).basis
        guard case .anchored(let money) = basis else { return nil }
        return money
    }

    func current(_ event: LedgerEvent, in book: LedgerBook) throws -> LedgerEvent {
        try #require(book.events.first { $0.id == event.id })
    }

    func eur(_ value: String) throws -> Money { try Money(value, currency: .eur) }
}
