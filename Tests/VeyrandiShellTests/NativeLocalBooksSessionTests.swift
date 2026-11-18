import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
@Suite("Accepted local-book presentation")
struct NativeLocalBooksSessionTests {
    @Test func emptyRegistryCreationIsReviewedAndPublishesOnlyAcknowledgedOriginal() async throws {
        let registry = try LocalBooksTestingRegistry()
        let observer = LocalBooksTestingObserver()
        let session = NativeLocalBooksSession(registry: registry, ledger: nil) { observer.values.append($0) }
        await session.load()
        #expect(session.value?.books.isEmpty == true)
        await session.prepareCreation(name: "Replacement")
        let original = try #require(session.creationReview)
        #expect(original.registry.books.isEmpty)
        #expect(original.book.name == "Replacement")
        #expect(await registry.creationCalls() == 0)
        #expect(observer.values.isEmpty)
        #expect(await session.acceptCreation() == false)
        #expect(session.creationReview == original)
        #expect(session.value?.books.isEmpty == true)
        #expect(observer.values.isEmpty)
        #expect(await session.acceptCreation())
        #expect(session.creationReview == nil)
        #expect(session.value?.selectedSpaceID == original.book.spaceID)
        #expect(observer.values == [try #require(session.value)])
        #expect(await registry.submittedOperations() == [original.operationID, original.operationID])
        #expect(await session.acceptCreation() == false)
        #expect(observer.values.count == 1)
    }

    @Test func renameOfTheOpenSpacePublishesTheRenamedRegistry() async throws {
        let registry = try LocalBooksTestingRegistry()
        let observer = LocalBooksTestingObserver()
        let session = NativeLocalBooksSession(registry: registry, ledger: nil) { observer.values.append($0) }
        await session.load()
        // The first acknowledgement of this registry fails; the retry keeps the original review.
        #expect(await session.create(name: "Synthetic home") == false)
        #expect(await session.create(name: "Synthetic home"))
        let book = try #require(session.value?.books.first)
        #expect(await session.rename(spaceID: book.spaceID, to: "Synthetic flat"))
        #expect(session.value?.books.first?.name == "Synthetic flat")
        #expect(observer.values.last?.books.first?.name == "Synthetic flat")
        #expect(await session.rename(spaceID: book.spaceID, to: " ") == false)
        #expect(session.failed)
        #expect(session.value?.books.first?.name == "Synthetic flat")
    }

    @Test func anotherNameAfterAFailedSaveCreatesTheSpaceWithThatName() async throws {
        let registry = try LocalBooksTestingRegistry()
        let session = NativeLocalBooksSession(registry: registry, ledger: nil) { _ in }
        await session.load()
        #expect(await session.create(name: "Synthetic home") == false)
        let kept = try #require(session.creationReview)
        // The person changes the name before the retry. The first save landed without its answer, so the retry
        // finishes that operation and renames its space: one space, with the name on screen.
        #expect(await session.create(name: "Synthetic travel"))
        #expect(session.value?.books.map(\.name) == ["Synthetic travel"])
        #expect(session.value?.books.map(\.spaceID) == [kept.book.spaceID])
        #expect(await registry.submittedOperations() == [kept.operationID, kept.operationID])
    }

    @Test func blankReplacementNameCannotProduceAReviewedCreation() async throws {
        let registry = try LocalBooksTestingRegistry()
        let session = NativeLocalBooksSession(registry: registry, ledger: nil) { _ in }
        await session.load()
        await session.prepareCreation(name: "  ")
        #expect(session.creationReview == nil)
        #expect(session.failed)
        #expect(await registry.creationCalls() == 0)
    }
}

private enum LocalBooksTestingError: Error { case unavailable }

@MainActor
private final class LocalBooksTestingObserver { var values: [NativeLocalRegistryRead] = [] }

/// Explicit acknowledgement-failure seam. Real on-disk creation/retirement is covered in Persistence tests.
private actor LocalBooksTestingRegistry: NativeLocalDataRegistry {
    private var value: NativeLocalRegistryRead
    private var accepted: NativeLocalBookCreationAcceptance?
    private var operations: [UUID] = []
    init() throws {
        value = try .init(
            basis: .init(storeID: UUID(), principal: .init(), revision: .initial), books: [], selectedSpaceID: nil)
    }
    func creationCalls() -> Int { operations.count }
    func rename(
        spaceID: SpaceID, to name: String, from registry: NativeLocalRegistryRead
    ) async throws -> NativeLocalRegistryRead {
        guard registry == value, let book = value.books.first(where: { $0.spaceID == spaceID }) else {
            throw DomainValidationError.conflict
        }
        let renamed = try NativeLocalBook(
            spaceID: book.spaceID, storeID: book.storeID, name: name, location: book.location)
        value = try .init(
            basis: .init(
                storeID: value.basis.storeID, principal: value.basis.principal,
                revision: value.basis.revision.advanced()),
            books: value.books.map { $0.spaceID == spaceID ? renamed : $0 }, selectedSpaceID: value.selectedSpaceID)
        return value
    }
    func submittedOperations() -> [UUID] { operations }
    func read() async throws -> NativeLocalRegistryRead { value }
    func prepareCreation(name: String) async throws -> NativeReviewedLocalBookCreation {
        try .init(
            registry: value,
            book: .init(spaceID: .init(), storeID: UUID(), name: name, location: .restored(directoryID: UUID())))
    }
    func create(
        _ review: NativeReviewedLocalBookCreation, at instant: Date
    ) async throws -> NativeLocalBookCreationAcceptance {
        operations.append(review.operationID)
        if let accepted {
            guard accepted.receipt.operationID == review.operationID else { throw DomainValidationError.conflict }
            return accepted
        }
        value = try .init(
            basis: .init(
                storeID: value.basis.storeID, principal: value.basis.principal,
                revision: value.basis.revision.advanced()),
            books: [review.book], selectedSpaceID: review.book.spaceID)
        accepted = try .init(
            receipt: .init(
                operationID: review.operationID, canonicalDigest: Data(repeating: 1, count: 32),
                book: review.book, acceptedAt: instant), registry: value)
        throw LocalBooksTestingError.unavailable
    }
    func creationReceipt(operationID: UUID) async throws -> NativeLocalBookCreationLookup? {
        accepted.map { .accepted($0.receipt) }
    }
    func restore(_ review: NativeReviewedLocalRestore, at instant: Date) async throws -> NativeLocalRestoreAcceptance {
        throw LocalBooksTestingError.unavailable
    }
    func lookup(operationID: UUID) async throws -> NativeLocalRestoreLookup? { nil }
    func importedSources(spaceID: SpaceID) async throws -> [NativeDataOriginalSource] { [] }
    func prepareSelection(
        spaceID: SpaceID, source: CalculationReadBasis
    ) async throws -> NativeReviewedLocalBookSelection { throw LocalBooksTestingError.unavailable }
    func select(
        _ review: NativeReviewedLocalBookSelection, at instant: Date
    ) async throws -> NativeLocalBookSelectionAcceptance { throw LocalBooksTestingError.unavailable }
    func selectionReceipt(operationID: UUID) async throws -> NativeLocalBookSelectionReceipt? { nil }
    func prepareDeletion(
        source: CalculationReadBasis, replacementSpaceID: SpaceID?
    ) async throws -> NativeReviewedLocalBookDeletion { throw LocalBooksTestingError.unavailable }
    func delete(
        _ review: NativeReviewedLocalBookDeletion, at instant: Date
    ) async throws -> NativeLocalBookDeletionAcceptance { throw LocalBooksTestingError.unavailable }
    func deletionReceipt(operationID: UUID) async throws -> NativeLocalBookDeletionReceipt? { nil }
}
