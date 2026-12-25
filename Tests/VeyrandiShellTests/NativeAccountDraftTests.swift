import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

@MainActor
struct NativeAccountDraftTests {
    private let locale = Locale(identifier: "en_US")

    @Test func anEmptyBalanceIsZeroAndTwoSavesMakeOneAccount() async throws {
        let (draft, ledger, repository) = try await harness(opening: "")
        async let first = draft.save(in: ledger, locale: locale)
        async let second = draft.save(in: ledger, locale: locale)
        let results = await [first, second]
        #expect(results.filter(\.self).count == 1)
        #expect(ledger.book?.accounts.map(\.id) == [draft.accountID])
        #expect(try ledger.book?.openings.map(\.amount) == [Money("0", currency: .eur)])
        #expect(await repository.commands.count == 1)
    }

    @Test func anUnknownOutcomeWaitsForTheCheckAndKeepsTheSavedValues() async throws {
        let (draft, ledger, repository) = try await harness(opening: "1,234.50")
        await repository.setFailures(acknowledgement: true, read: true)
        #expect(await draft.save(in: ledger, locale: locale) == false)
        #expect(ledger.failure == .unknownOutcome)
        #expect(await draft.save(in: ledger, locale: locale) == false)
        #expect(await repository.commands.count == 1)
        await repository.setFailures(acknowledgement: false, read: false)
        await ledger.load()
        #expect(ledger.book?.accounts.map(\.id) == [draft.accountID])
        draft.opening = "9"
        #expect(try draft.saved?.opening == Money("1234.50", currency: .eur))
    }

    @Test func aRefusedSaveKeepsTheEntriesAndTheNextSaveUsesTheNewBalance() async throws {
        let (draft, ledger, repository) = try await harness(opening: "100")
        await repository.rejectOriginalSave(true)
        #expect(await draft.save(in: ledger, locale: locale) == false)
        #expect(ledger.failure != .unknownOutcome)
        #expect(ledger.book?.accounts.isEmpty == true)
        #expect(draft.name == "Everyday")
        await repository.rejectOriginalSave(false)
        draft.opening = "250"
        #expect(await draft.save(in: ledger, locale: locale))
        #expect(ledger.book?.accounts.map(\.id) == [draft.accountID])
        #expect(try ledger.book?.openings.map(\.amount) == [Money("250", currency: .eur)])
    }

    @Test func aTextThatIsNoAmountBlocksTheSave() async throws {
        let (draft, ledger, repository) = try await harness(opening: "-")
        #expect(draft.blocked(locale) != nil)
        #expect(await draft.save(in: ledger, locale: locale) == false)
        #expect(await repository.commands.isEmpty)
    }

    private func harness(
        opening: String
    ) async throws -> (NativeAccountDraft, NativeLedgerSession, EntryTestRepository) {
        let space = SpaceID()
        let repository = try EntryTestRepository(LedgerBook(spaceID: space))
        let reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: EntryTestDraftStore(),
            entryDefaultsStore: EntryTestDefaultsStore(try .init(defaultUnits: [])),
            reviewStore: reviews, planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID(), now: Date.init)
        await ledger.load()
        let draft = NativeAccountDraft(now: Date(timeIntervalSince1970: 1_790_251_200), type: .bank)
        draft.choose(.eur)
        draft.name = "Everyday"
        draft.opening = opening
        return (draft, ledger, repository)
    }
}
