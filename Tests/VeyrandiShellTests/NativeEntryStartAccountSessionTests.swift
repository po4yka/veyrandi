import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct NativeEntryStartAccountSessionTests {
    @Test func aNewExpenseStartsFromTheOnlyAccountWithNoDefault() async throws {
        let space = SpaceID(), instant = Date(timeIntervalSince1970: 1_790_208_000)
        let date = try FinancialDate(year: 2026, month: 9, day: 24)
        let setup = NativeAccountSetup()
        let command = try setup.command(
            .init(name: "Cash", type: .cash, opening: Money("0", currency: .eur), date: date),
            spaceID: space, deviceID: UUID(), instant: instant)
        let book = try LedgerBook(spaceID: space).applying(command, at: instant).book
        let repository = try EntryTestRepository(book)
        let reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: EntryTestDraftStore(),
            entryDefaultsStore: EntryTestDefaultsStore(try .init()),
            reviewStore: reviews, planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID(), now: Date.init)
        await ledger.load()
        let entry = NativeEntrySession(ledger: ledger)
        await entry.loadDrafts()
        await entry.start(date: date, locale: .init(identifier: "en_US"), mode: .amountFirst)
        #expect(entry.draft?.source?.id == setup.unitID)
        #expect(await entry.canCloseWithoutConfirmation())
    }
}
