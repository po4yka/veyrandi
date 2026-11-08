import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// A subscription can store one expense category (owner decision 2026-11-08).
struct NativeSubscriptionCategoryTests {
    private struct Book {
        let fixture: NativeLedgerFixture
        let base: LedgerBook
        let streaming: VeyrandiCore.Category
        let salary: VeyrandiCore.Category

        init() throws {
            fixture = try NativeLedgerFixture()
            let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
            streaming = try .init(metadata: metadata, name: "Streaming", icon: .calendarSync, color: .subscriptions)
            salary = try .init(metadata: metadata, name: "Salary", applicability: .income, color: .health)
            base = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
                .applying(
                    fixture.command("categories", [.category(streaming), .category(salary)]), at: fixture.instant
                ).book
        }

        func owner(category: VeyrandiCore.Category?) throws -> SubscriptionPlan {
            let owner = try NativeSubscriptionOwnerTests().annual(fixture)
            let profile = try SubscriptionProfile(
                kind: .video, category: category.map { .init(spaceID: fixture.space, id: $0.id) })
            return try NativeSubscriptionEditing.profile(owner, profile: profile, at: fixture.instant)
        }
    }

    @Test func theCategorySurvivesTheArchiveAndRestoreMapsIt() throws {
        let book = try Book()
        let owner = try book.owner(category: book.streaming)
        let command = try NativeSubscriptionOwnerTests().ownerCommand(
            owner, original: nil, read: book.fixture.read(book.base), fixture: book.fixture)
        let saved = try book.base.applying(command, at: book.fixture.instant).book
        let archive = try LedgerArchive.decode(LedgerArchive.encode(saved), spaceID: book.fixture.space)
        #expect(archive == saved)
        #expect(archive.planning.subscriptions.first?.subscription.profile.category?.id == book.streaming.id)
        let restored = try LedgerRestore.rebuild(archive, destination: SpaceID())
        let category = try #require(restored.book.catalog.categories.first { $0.name == "Streaming" })
        let profile = try #require(restored.book.planning.subscriptions.first?.subscription.profile)
        #expect(profile.category?.id == category.id)
        #expect(profile.category?.spaceID == restored.book.spaceID)
    }

    @Test func aCategoryFromAnotherSpaceIsRefused() throws {
        let book = try Book()
        let foreign = try SubscriptionProfile(category: .init(spaceID: SpaceID(), id: book.streaming.id))
        let owner = try NativeSubscriptionOwnerTests().annual(book.fixture)
        #expect(throws: DomainValidationError.self) {
            try NativeSubscriptionEditing.profile(owner, profile: foreign, at: book.fixture.instant)
        }
    }

    @Test func reviewRefusesAnIncomeOrMissingCategory() throws {
        let book = try Book()
        let review = { (owner: SubscriptionPlan) in
            try NativeSubscriptionOwnerTests().ownerCommand(
                owner, original: nil, read: book.fixture.read(book.base), fixture: book.fixture)
        }
        #expect(throws: DomainValidationError.self) { try review(book.owner(category: book.salary)) }
        let missing = try VeyrandiCore.Category(
            metadata: .init(spaceID: book.fixture.space, createdAt: book.fixture.instant), name: "Gone",
            color: .fees)
        #expect(throws: DomainValidationError.self) { try review(book.owner(category: missing)) }
    }

    @Test func plannedChargesAndTheMarkCarryTheCategoryColor() throws {
        let book = try Book()
        let owner = try book.owner(category: book.streaming)
        let command = try NativeSubscriptionOwnerTests().ownerCommand(
            owner, original: nil, read: book.fixture.read(book.base), fixture: book.fixture)
        let saved = try book.base.applying(command, at: book.fixture.instant).book
        let window = try FinancialDateRange(start: book.fixture.day, end: book.fixture.day.adding(days: 400))
        let items = try NativePlannedCalendar.items(in: saved, window: window, asOf: book.fixture.day)
        let charge = try #require(items.first)
        #expect(charge.identity == .subscription(.subscriptions))
        let plain = try book.base.applying(
            NativeSubscriptionOwnerTests().ownerCommand(
                try book.owner(category: nil), original: nil, read: book.fixture.read(book.base),
                fixture: book.fixture), at: book.fixture.instant
        ).book
        let plainItems = try NativePlannedCalendar.items(in: plain, window: window, asOf: book.fixture.day)
        #expect(plainItems.first?.identity == .subscription(nil))
    }
}
