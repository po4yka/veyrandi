import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeEntryRuleActionTests {
    private func session() async throws -> (NativeEntrySession, VeyrandiCore.Category, ScopedReference<Counterparty>) {
        let space = SpaceID(), instant = Date(timeIntervalSince1970: 1_790_208_000)
        let date = try FinancialDate(year: 2026, month: 9, day: 24)
        let setup = NativeAccountSetup()
        let account = try setup.command(
            .init(name: "Source", type: .bank, opening: Money("500", currency: .eur), date: date),
            spaceID: space, deviceID: UUID(), instant: instant)
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let food = try VeyrandiCore.Category(metadata: metadata, name: "Food", color: .housing)
        let shop = try Counterparty(metadata: metadata, name: "Corner shop")
        let shopReference = ScopedReference<Counterparty>(spaceID: space, id: shop.id)
        let rule = try ClassificationRule(
            metadata: metadata, rank: 1, conditions: [.counterparty(shopReference)],
            action: .init(category: .init(spaceID: space, id: food.id)))
        let catalog = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "catalog"),
            operations: [.category(food), .counterparty(shop), .rule(rule)], authorDeviceID: UUID(),
            detailedHistory: false)
        var book = try LedgerBook(spaceID: space).applying(account, at: instant).book
        book = try book.applying(catalog, at: instant).book
        let repository = try EntryTestRepository(book), drafts = EntryTestDraftStore()
        let defaults = EntryTestDefaultsStore(try .init(defaultUnits: [.init(spaceID: space, id: setup.unitID)]))
        let reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: drafts, entryDefaultsStore: defaults, reviewStore: reviews,
            planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID(), now: Date.init)
        await ledger.load()
        let entry = NativeEntrySession(ledger: ledger)
        await entry.loadDrafts()
        await entry.start(date: date, locale: .init(identifier: "en_US"))
        return (entry, food, shopReference)
    }

    @Test func aMatchingRuleFillsTheCategoryAndIsConfirmed() async throws {
        let (entry, food, shop) = try await session()
        #expect(entry.useSuggestedRule() == false)
        await entry.change {
            $0.counterparty = shop; $0.category = nil
        }
        #expect(entry.useSuggestedRule())
        #expect(entry.draft?.category?.id == food.id)
        #expect(entry.draft?.ruleChoiceConfirmed == true)
    }

    @Test func noDraftMeansNoSuggestedRule() async throws {
        let (entry, _, _) = try await session()
        #expect(await entry.discard())
        #expect(entry.draft == nil)
        #expect(entry.useSuggestedRule() == false)
    }
}
