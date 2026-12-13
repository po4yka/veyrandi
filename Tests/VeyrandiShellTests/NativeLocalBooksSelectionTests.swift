import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
@Suite("Local-book selection: reviewed before switching, retained on failure")
struct NativeLocalBooksSelectionTests {
    @Test func aFailedReadIsReportedUntilARetryReadsTheRegistry() async throws {
        let (ledger, registry) = try await selectionHarness()
        await registry.failReads(true)
        let session = NativeLocalBooksSession(registry: registry, ledger: ledger, now: Date.init) { _ in }
        await session.load()
        #expect(session.failed && session.value == nil)
        await registry.failReads(false)
        await session.load()
        #expect(!session.failed)
        #expect(session.value == (try await registry.read()))
    }

    @Test func selectionIsReviewedFirstAndPublishedOnlyAfterAcceptance() async throws {
        let (ledger, registry) = try await selectionHarness()
        let observer = LocalBooksSelectionObserver()
        let session = NativeLocalBooksSession(registry: registry, ledger: ledger, now: Date.init) {
            observer.values.append($0)
        }
        await session.load()
        let before = try #require(session.value)
        await session.prepare(spaceID: registry.target.spaceID)
        let review = try #require(session.review)
        #expect(review.target.spaceID == registry.target.spaceID)
        #expect(review.source == ledger.financialRead?.basis)
        #expect(session.value == before && observer.values.isEmpty)
        #expect(await registry.submitted.isEmpty)
        #expect(await session.acceptSelection())
        #expect(session.review == nil && !session.failed)
        #expect(session.value?.selectedSpaceID == registry.target.spaceID)
        #expect(observer.values == [try #require(session.value)])
        #expect(await registry.submitted == [review.operationID])
    }

    @Test func aFailedAcceptanceKeepsTheOriginalReviewForItsRetry() async throws {
        let (ledger, registry) = try await selectionHarness()
        let observer = LocalBooksSelectionObserver()
        let session = NativeLocalBooksSession(registry: registry, ledger: ledger, now: Date.init) {
            observer.values.append($0)
        }
        await session.load()
        await session.prepare(spaceID: registry.target.spaceID)
        let review = try #require(session.review)
        await registry.failNextSelection()
        #expect(await session.acceptSelection() == false)
        #expect(session.failed && session.review == review)
        #expect(session.value?.selectedSpaceID == ledger.spaceID && observer.values.isEmpty)
        #expect(await session.acceptSelection())
        #expect(await registry.submitted == [review.operationID, review.operationID])
        #expect(observer.values.map(\.selectedSpaceID) == [registry.target.spaceID])
    }

    @Test func anUnknownBookOrAPausedReviewCannotSwitchBooks() async throws {
        let (ledger, registry) = try await selectionHarness()
        let session = NativeLocalBooksSession(registry: registry, ledger: ledger, now: Date.init) { _ in }
        await session.load()
        await session.prepare(spaceID: SpaceID())
        #expect(session.failed && session.review == nil)
        #expect(await session.acceptSelection() == false)
        await session.prepare(spaceID: registry.target.spaceID)
        #expect(session.review != nil && !session.failed)
        session.pauseReview()
        #expect(session.review == nil)
        #expect(await session.acceptSelection() == false)
        #expect(await registry.submitted.isEmpty)
    }

    @Test func withoutAnAcceptedLedgerNoSelectionIsReviewed() async throws {
        let (_, registry) = try await selectionHarness()
        let session = NativeLocalBooksSession(registry: registry, ledger: nil, now: Date.init) { _ in }
        await session.load()
        await session.prepare(spaceID: registry.target.spaceID)
        #expect(session.review == nil && !session.failed)
        #expect(await session.acceptSelection() == false)
        #expect(await registry.reviews == 0)
    }

    @Test func aSecondCreationRequestCannotReplaceTheOpenReview() async throws {
        let (ledger, registry) = try await selectionHarness()
        let session = NativeLocalBooksSession(registry: registry, ledger: ledger, now: Date.init) { _ in }
        await session.prepareCreation(name: "First copy")
        let original = try #require(session.creationReview)
        await session.prepareCreation(name: "Second copy")
        #expect(session.creationReview == original)
        #expect(original.book.name == "First copy")
    }

    private func selectionHarness() async throws -> (NativeLedgerSession, LocalBooksSelectionRegistry) {
        let space = SpaceID(), instant = Date(timeIntervalSince1970: 1_790_208_000)
        let date = try FinancialDate(year: 2026, month: 9, day: 24)
        let setup = NativeAccountSetup()
        let command = try setup.command(
            .init(name: "Source", type: .bank, opening: Money("500", currency: .eur), date: date),
            spaceID: space, deviceID: UUID(), instant: instant)
        let book = try LedgerBook(spaceID: space).applying(command, at: instant).book
        let repository = try EntryTestRepository(book)
        let reviews = NativeTestReviewStore()
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: EntryTestDraftStore(),
            entryDefaultsStore: EntryTestDefaultsStore(try .init()), reviewStore: reviews,
            planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: reviews),
            spaceID: space, deviceID: UUID(), now: Date.init)
        await ledger.load()
        let basis = try #require(ledger.financialRead?.basis)
        return (ledger, try LocalBooksSelectionRegistry(source: basis))
    }
}

private enum LocalBooksSelectionFailure: Error { case unavailable }

@MainActor
private final class LocalBooksSelectionObserver { var values: [NativeLocalRegistryRead] = [] }

private actor LocalBooksSelectionRegistry: NativeLocalDataRegistry {
    nonisolated let target: CalculationReadBasis
    private var value: NativeLocalRegistryRead
    private var readsFail = false
    private var failSelection = false
    private(set) var reviews = 0
    private(set) var submitted: [UUID] = []

    init(source: CalculationReadBasis) throws {
        let targetSpace = SpaceID()
        target = try .init(
            spaceID: targetSpace, principal: source.principal, storeID: UUID(), storeGeneration: .initial,
            accessRevision: .init(spaceID: targetSpace, generation: .initial))
        value = try .init(
            basis: .init(storeID: UUID(), principal: source.principal, revision: .initial),
            books: [
                .init(
                    spaceID: source.spaceID, storeID: source.storeID, name: "Synthetic source",
                    location: .current(ledgerFilename: "ledger.sqlite")),
                .init(
                    spaceID: target.spaceID, storeID: target.storeID, name: "Synthetic target",
                    location: .restored(directoryID: UUID())),
            ],
            selectedSpaceID: source.spaceID)
    }
    func failReads(_ value: Bool) { readsFail = value }
    func failNextSelection() { failSelection = true }
    func read() throws -> NativeLocalRegistryRead {
        guard !readsFail else { throw LocalBooksSelectionFailure.unavailable }
        return value
    }
    func prepareSelection(spaceID: SpaceID, source: CalculationReadBasis) throws -> NativeReviewedLocalBookSelection {
        reviews += 1
        guard spaceID == target.spaceID else { throw DomainValidationError.scopeMismatch }
        return try .init(registry: value, source: source, target: target)
    }
    func select(
        _ review: NativeReviewedLocalBookSelection, at instant: Date
    ) throws -> NativeLocalBookSelectionAcceptance {
        submitted.append(review.operationID)
        if failSelection { failSelection = false; throw LocalBooksSelectionFailure.unavailable }
        guard review.registry == value else { throw DomainValidationError.conflict }
        value = try .init(
            basis: .init(
                storeID: value.basis.storeID, principal: value.basis.principal,
                revision: value.basis.revision.advanced()),
            books: value.books, selectedSpaceID: review.target.spaceID)
        return .init(
            receipt: try .init(
                operationID: review.operationID, canonicalDigest: Data(repeating: 3, count: 32),
                sourceSpaceID: review.source.spaceID, targetSpaceID: review.target.spaceID, acceptedAt: instant),
            registry: value)
    }
    func prepareCreation(name: String) throws -> NativeReviewedLocalBookCreation {
        try .init(
            registry: value,
            book: .init(spaceID: .init(), storeID: UUID(), name: name, location: .restored(directoryID: UUID())))
    }
    func restore(_ review: NativeReviewedLocalRestore, at instant: Date) throws -> NativeLocalRestoreAcceptance {
        throw LocalBooksSelectionFailure.unavailable
    }
    func lookup(operationID: UUID) -> NativeLocalRestoreLookup? { nil }
    func importedSources(spaceID: SpaceID) -> [NativeDataOriginalSource] { [] }
    func selectionReceipt(operationID: UUID) -> NativeLocalBookSelectionReceipt? { nil }
    func prepareDeletion(
        source: CalculationReadBasis, replacementSpaceID: SpaceID?
    ) throws -> NativeReviewedLocalBookDeletion { throw LocalBooksSelectionFailure.unavailable }
    func delete(
        _ review: NativeReviewedLocalBookDeletion, at instant: Date
    ) throws -> NativeLocalBookDeletionAcceptance { throw LocalBooksSelectionFailure.unavailable }
    func deletionReceipt(operationID: UUID) -> NativeLocalBookDeletionReceipt? { nil }
    func create(
        _ review: NativeReviewedLocalBookCreation, at instant: Date
    ) throws -> NativeLocalBookCreationAcceptance { throw LocalBooksSelectionFailure.unavailable }
    func creationReceipt(operationID: UUID) -> NativeLocalBookCreationLookup? { nil }
}
