import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

@MainActor
struct NativeEntryDefaultCategoryTests {
    private func session() async throws -> (NativeEntrySession, VeyrandiCore.Category, FinancialDate) {
        let space = SpaceID(), instant = Date(timeIntervalSince1970: 1_790_208_000)
        let date = try FinancialDate(year: 2026, month: 9, day: 24)
        let setup = NativeAccountSetup()
        let account = try setup.command(
            .init(name: "Source", type: .bank, opening: Money("500", currency: .eur), date: date),
            spaceID: space, deviceID: UUID(), instant: instant)
        var book = try LedgerBook(spaceID: space).applying(account, at: instant).book
        let food = try VeyrandiCore.Category(
            metadata: RecordMetadata(spaceID: space, createdAt: instant), name: "Food", color: .housing)
        let categoryCommand = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "category"), operations: [.category(food)],
            authorDeviceID: UUID(), detailedHistory: false)
        book = try book.applying(categoryCommand, at: instant).book
        let reference = ScopedReference<VeyrandiCore.Category>(spaceID: space, id: food.id)
        let defaults = EntryTestDefaultsStore(
            try NativeEntryDefaults(defaultUnits: [.init(spaceID: space, id: setup.unitID)])
                .selectingCategory(reference, in: book))
        let repository = try EntryTestRepository(book), drafts = EntryTestDraftStore()
        let reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: drafts, entryDefaultsStore: defaults, reviewStore: reviews,
            planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID(), now: Date.init)
        await ledger.load()
        let entry = NativeEntrySession(ledger: ledger)
        await entry.loadDrafts()
        return (entry, food, date)
    }

    @Test func aNewExpenseStartsWithTheDefaultCategory() async throws {
        let (entry, food, date) = try await session()
        await entry.start(date: date, locale: .init(identifier: "en_US"))
        #expect(entry.draft?.category?.id == food.id)
    }

    @Test func aTransferStartsWithNoCategory() async throws {
        let (entry, _, date) = try await session()
        await entry.start(date: date, kind: .transfer, locale: .init(identifier: "en_US"))
        #expect(entry.draft?.category == nil)
    }

    @Test func aSavedDraftResumesByIdentifierAndAnUnknownOneDoesNot() async throws {
        let (entry, _, date) = try await session()
        await entry.start(date: date, locale: .init(identifier: "en_US"))
        await entry.change { $0.amountText = "7." }
        let draft = try #require(entry.draft)
        #expect(await entry.pause())
        #expect(entry.draft == nil)
        #expect(await entry.resumeSavedDraft(id: UUID()) == false)
        #expect(entry.draft == nil)
        #expect(await entry.resumeSavedDraft(id: draft.id))
        #expect(entry.draft?.amountText == "7.")
    }
}
