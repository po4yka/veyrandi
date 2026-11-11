import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryPreferenceTests {
    @Test func theDefaultCategoryIsKeptPerSpaceAndAnArchivedOneIsNotUsed() throws {
        let fixture = try NativeEntryFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let food = try VeyrandiCore.Category(metadata: metadata, name: "Food", color: .housing)
        let book = try LedgerBook(spaceID: fixture.space).applying(
            fixture.command("setup", [.account(fixture.source), .unit(fixture.sourceUnit), .category(food)]),
            at: fixture.instant
        ).book
        let reference = ScopedReference<VeyrandiCore.Category>(spaceID: fixture.space, id: food.id)
        let defaults = try NativeEntryDefaults().selectingCategory(reference, in: book)
        #expect(defaults.category(in: book) == reference)
        #expect(defaults.category(in: try LedgerBook(spaceID: SpaceID())) == nil)
        let archived = try VeyrandiCore.Category(
            id: food.id, metadata: RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant, state: .archived),
            name: "Food", color: .housing)
        let archive = try fixture.command(
            "archive", [.category(archived)],
            identity: CommandIdentity(
                payloadDigest: "archive",
                expectedRevisions: [.init(target: .category(reference), revision: food.metadata.revision)]))
        let later = try book.applying(archive, at: fixture.instant).book
        #expect(defaults.category(in: later) == nil)
    }

    @Test func lastUsedDateIsTheDateOfTheNewestRecordAndTodayOtherwise() throws {
        let fixture = try NativeEntryFixture()
        let empty = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let today = try FinancialDate(year: 2026, month: 10, day: 2)
        let lastUsed = try NativeEntryDefaults(dateMode: .lastUsed)
        #expect(lastUsed.startDate(today: today, book: empty) == today)
        let book = try empty.applying(fixture.command("transfer", [.event(fixture.transfer())]), at: fixture.instant)
            .book
        #expect(lastUsed.startDate(today: today, book: book) == fixture.day)
        #expect(try NativeEntryDefaults().startDate(today: today, book: book) == today)
    }

    @Test(arguments: [
        ("12.50+3.2", "en_US", "15.7"), ("100-25.5+0.5", "en_US", "75"), ("12,5+3", "ru_RU", "15.5"),
        ("-5+10", "en_US", "5"), ("42", "en_US", "42"),
    ])
    func arithmeticAddsAndSubtractsExactly(text: String, locale: String, expected: String) throws {
        let value = try NativeEntryArithmetic.evaluate(text, maximumFractionDigits: 2, localeIdentifier: locale)
        #expect(value == (try ExactDecimal(expected)))
    }

    @Test func arithmeticRefusesAnEmptyTermOrAnotherOperator() {
        for text in ["12+", "+", "3*4", "1++2"] {
            #expect(throws: DomainValidationError.self) {
                try NativeEntryArithmetic.evaluate(text, maximumFractionDigits: 2, localeIdentifier: "en_US")
            }
        }
    }
}
