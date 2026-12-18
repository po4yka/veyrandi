import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryCategoryChipTests {
    private let fixture: NativeEntryFixture
    private let metadata: RecordMetadata
    private let today: FinancialDate

    init() throws {
        fixture = try NativeEntryFixture()
        metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        today = try FinancialDate(year: 2026, month: 11, day: 23)
    }

    private func category(
        _ name: String, applicability: CategoryApplicability = .expense, state: LifecycleState = .active
    ) throws -> VeyrandiCore.Category {
        try .init(
            metadata: RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant, state: state),
            name: name, applicability: applicability, color: .housing)
    }

    private func records(
        _ count: Int, of category: VeyrandiCore.Category, daysAgo: Int = 0, purpose: ComponentPurpose = .expense
    ) throws -> [LedgerEvent] {
        try (0..<count).map { _ in
            let component = try EventComponent(
                metadata: metadata, purpose: purpose, amount: Money("1", currency: .eur))
            let reference = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
            let move = try AccountMovement(
                metadata: metadata, component: reference, unit: fixture.sourceUnit,
                amount: Money(purpose == .income ? "1" : "-1", currency: .eur))
            let split = try ClassificationSplit(
                metadata: metadata, component: reference, amount: Money("1", currency: .eur),
                category: .init(spaceID: fixture.space, id: category.id))
            return try LedgerEvent(
                metadata: metadata,
                dates: .init(financialDate: today.adding(days: -daysAgo), recordedAt: fixture.instant),
                content: .init(components: [component], movements: [move], classifications: [split]))
        }
    }

    private func book(_ categories: [VeyrandiCore.Category], _ events: [LedgerEvent]) throws -> LedgerBook {
        try LedgerBook(spaceID: fixture.space).applying(
            fixture.command(
                "setup",
                [.account(fixture.source), .unit(fixture.sourceUnit)] + categories.map { .category($0) }
                    + events.map { .event($0) }),
            at: fixture.instant
        ).book
    }

    private func chips(
        _ kind: NativeEntryKind = .expense, categories: [VeyrandiCore.Category], events: [LedgerEvent] = []
    ) throws -> [String] {
        try NativeEntryCategoryChips.chips(for: kind, in: book(categories, events), today: today).map(\.name)
    }

    @Test func theMostUsedCategoriesAreInOrderOfTheNames() throws {
        let (groceries, transport, health) = try (category("Groceries"), category("Transport"), category("Health"))
        let events = try records(9, of: groceries) + records(4, of: transport, daysAgo: 30) + records(1, of: health)
        #expect(
            try chips(categories: [health, transport, groceries], events: events)
                == ["Groceries", "Health", "Transport"])
    }

    @Test func aSaveMovesNoChip() throws {
        let (groceries, eating) = try (category("Groceries"), category("Eating out"))
        let before = try records(3, of: groceries) + records(2, of: eating)
        let after = try before + records(2, of: eating)
        #expect(try chips(categories: [groceries, eating], events: before) == ["Eating out", "Groceries"])
        #expect(try chips(categories: [groceries, eating], events: after) == ["Eating out", "Groceries"])
    }

    @Test func theCategoryWithTheFewestRecordsIsLeftOut() throws {
        let names = ["Bus", "Cafe", "Food", "Gym", "Pets", "Rent", "Zoo"]
        let categories = try names.map { try category($0) }
        let events = try categories.enumerated().flatMap { index, value in
            try records(value.name == "Bus" ? 1 : index + 2, of: value)
        }
        #expect(try chips(categories: categories, events: events) == ["Cafe", "Food", "Gym", "Pets", "Rent", "Zoo"])
    }

    @Test func aRecordBeforeThePeriodDoesNotCount() throws {
        let (rent, cafes) = try (category("Rent"), category("Cafes"))
        let others = try ["Bus", "Food", "Gym", "Pets", "Tea", "Zoo"].map { try category($0) }
        let events =
            try records(30, of: rent, daysAgo: 120) + records(2, of: cafes, daysAgo: 10)
            + others.flatMap { try records(1, of: $0) }
        let shown = try chips(categories: [rent, cafes] + others, events: events)
        #expect(shown.contains("Cafes"))
        #expect(!shown.contains("Rent"))
    }

    @Test func thePeriodIsNinetyCalendarDaysThatEndToday() throws {
        #expect(try today.adding(days: -89) == FinancialDate(year: 2026, month: 8, day: 26))
        let (edge, twice, once) = try (category("Edge"), category("Twice"), category("Once"))
        let events =
            try records(1, of: edge, daysAgo: 89) + records(1, of: edge, daysAgo: 90)
            + records(2, of: twice) + records(1, of: once)
        #expect(try chips(categories: [edge, twice, once], events: events) == ["Edge", "Once", "Twice"])
    }

    @Test func aRecordAfterTodayDoesNotCount() throws {
        let (later, now) = try (category("Later"), category("Now"))
        let events = try records(3, of: later, daysAgo: -1) + records(1, of: now)
        #expect(try chips(categories: [later, now], events: events) == ["Later", "Now"])
    }

    @Test func equalCountsAreInOrderOfTheNames() throws {
        let (cafes, books) = try (category("Cafes"), category("Books"))
        let events = try records(2, of: cafes) + records(2, of: books)
        #expect(try chips(categories: [cafes, books], events: events) == ["Books", "Cafes"])
    }

    @Test func aCategoryOfTheOtherTypeIsNotAChip() throws {
        let (salary, food) = try (category("Salary", applicability: .income), category("Food"))
        let events = try records(12, of: salary, purpose: .income) + records(1, of: food)
        #expect(try chips(categories: [salary, food], events: events) == ["Food"])
        #expect(try chips(.income, categories: [salary, food], events: events) == ["Salary"])
    }

    @Test func anArchivedCategoryIsNotAChip() throws {
        let (old, food, bus) = try (category("Old", state: .archived), category("Food"), category("Bus"))
        let events = try records(5, of: old) + records(2, of: food) + records(1, of: bus)
        #expect(try chips(categories: [old, food, bus], events: events) == ["Bus", "Food"])
    }

    @Test func withNoRecordInThePeriodTheFirstSixAreInOrderOfTheNames() throws {
        let categories = try ["Rent", "Food", "Bus", "Cafe", "Gym", "Pets", "Zoo", "Books"].map { try category($0) }
        let events = try records(3, of: categories[6], daysAgo: 200)
        #expect(
            try chips(categories: categories, events: events) == ["Books", "Bus", "Cafe", "Food", "Gym", "Pets"])
        #expect(try chips(categories: categories) == ["Books", "Bus", "Cafe", "Food", "Gym", "Pets"])
    }

    @Test func aRemovedRecordDoesNotCount() throws {
        let six = try ["Bus", "Cafe", "Food", "Gym", "Pets", "Rent"].map { try category($0) }
        let zoo = try category("Zoo")
        let extra = try records(1, of: zoo)[0]
        let events = try six.flatMap { try records($0.name == "Rent" ? 2 : 3, of: $0) } + records(2, of: zoo)
        let saved = try book(six + [zoo], events + [extra])
        #expect(NativeEntryCategoryChips.chips(for: .expense, in: saved, today: today).map(\.name).contains("Zoo"))
        let removed = try saved.applying(
            NativeRecordActions.trash(
                [.init(spaceID: fixture.space, id: extra.id)], book: saved, deviceID: fixture.device,
                operationID: UUID(), at: fixture.instant),
            at: fixture.instant
        ).book
        #expect(
            NativeEntryCategoryChips.chips(for: .expense, in: removed, today: today).map(\.name)
                == ["Bus", "Cafe", "Food", "Gym", "Pets", "Rent"])
    }

    @Test func theRecordInTheFormDoesNotChangeTheOrder() throws {
        let (cafes, books) = try (category("Cafes"), category("Books"))
        let added = try records(1, of: cafes)[0]
        let before = try book([cafes, books], records(2, of: cafes) + records(2, of: books))
        let after = try book([cafes, books], records(2, of: cafes) + records(2, of: books) + [added])
        for value in [before, after] {
            #expect(
                NativeEntryCategoryChips.chips(for: .expense, in: value, today: today, excluding: added.id).map(\.name)
                    == ["Books", "Cafes"])
        }
    }
}
