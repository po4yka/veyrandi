import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeDataDeletionSessionTests {
    @Test("Preparing local deletion reviews the exact current book without dispatch or financial invalidation")
    func preparesExplicitOriginalReviewBeforeDispatch() async throws {
        let fixture = try ExportPresentationFixture()
        let current = await fixture.registry.read()
        let store = DeletionPresentationStore(registry: fixture.registry)
        var invalidations = 0
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store,
                source: { space in
                    try await fixture.repository.read(spaceID: space)
                }), now: Date.init, mayDisclose: { true }, onRetired: { _ in invalidations += 1 }, onContinue: { _ in })
        await session.load()
        await session.prepare(replacementSpaceID: nil)
        #expect(session.review?.registry == current)
        #expect(session.review?.source == fixture.archive.books.first?.source.basis)
        #expect(await store.dispatches == 0)
        #expect(invalidations == 0)
    }

    @Test("Lock during awaited current-source reading prevents deletion disclosure and dispatch")
    func sourceReadMustRecheckDisclosure() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        let gate = DeletionDisclosureGate()
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store,
                source: { space in
                    try await fixture.repository.read(spaceID: space)
                }), now: Date.init, mayDisclose: { gate.allowed }, onRetired: { _ in }, onContinue: { _ in })
        await session.load()
        await fixture.repository.onNextRead { await MainActor.run { gate.allowed = false } }
        await session.prepare(replacementSpaceID: nil)
        #expect(!gate.allowed)
        #expect(session.review == nil)
        #expect(await store.dispatches == 0)
    }
}
@MainActor
extension NativeDataDeletionSessionTests {
    @Test("Actual retirement invalidates financial context while the original receipt survives until acknowledgement")
    func acceptedResultIsRetainedBeforeExplicitContinuation() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        var retired = 0, continued = 0
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store,
                source: { space in
                    try await fixture.repository.read(spaceID: space)
                }), now: Date.init, mayDisclose: { true }, onRetired: { _ in retired += 1 },
            onContinue: { _ in continued += 1 })
        await session.load(); await session.prepare(replacementSpaceID: nil)
        let original = try #require(session.review)
        #expect(await session.accept())
        #expect(session.accepted?.receipt.operationID == original.operationID)
        #expect(session.hasUnacknowledgedResult && retired == 1 && continued == 0)
        #expect(await store.dispatches == 1)
        await session.acknowledgeResult()
        #expect(!session.hasUnacknowledgedResult && continued == 1)
    }

    @Test("A foreign acceptance context is withheld instead of invalidating or mounting another owner's scope")
    func foreignReturnedContextCannotPublishAResult() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        await store.returnForeignResult()
        var invalidations = 0
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store,
                source: { space in
                    try await fixture.repository.read(spaceID: space)
                }), now: Date.init, mayDisclose: { true }, onRetired: { _ in invalidations += 1 }, onContinue: { _ in })
        await session.load(); await session.prepare(replacementSpaceID: nil)
        #expect(!(await session.accept()))
        #expect(session.accepted == nil && invalidations == 0)
        #expect(session.failed)
    }

    @Test("Lost acknowledgement resolves the original deletion receipt without dispatching another operation")
    func unknownOutcomeChecksOriginalReceipt() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        await store.configure(deferred: false, lostAcknowledgement: true)
        var retired = 0
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store,
                source: { space in
                    try await fixture.repository.read(spaceID: space)
                }), now: Date.init, mayDisclose: { true }, onRetired: { _ in retired += 1 }, onContinue: { _ in })
        await session.load(); await session.prepare(replacementSpaceID: nil)
        let original = try #require(session.review)
        #expect(!(await session.accept()))
        #expect(session.unknown && session.review == original)
        await session.checkOriginalResult()
        #expect(session.accepted?.receipt.operationID == original.operationID)
        #expect(!session.unknown && retired == 1)
        #expect(await store.dispatches == 1)
    }

    @Test("Unknown deletion stays recoverable outside Settings and retries only after checking its original receipt")
    func unknownResultHasProtectedOriginalRecovery() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        await store.configure(deferred: false, lostAcknowledgement: true)
        let gate = DeletionDisclosureGate()
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store,
                source: { space in try await fixture.repository.read(spaceID: space) }),
            now: Date.init, mayDisclose: { gate.allowed }, onRetired: { _ in }, onContinue: { _ in })
        await session.load(); await session.prepare(replacementSpaceID: nil)
        let original = try #require(session.review)
        #expect(!(await session.accept()))
        #expect(session.hasPendingResult)
        gate.allowed = false
        #expect(!(await session.retryOriginalDeletion()))
        #expect(session.unknown && session.review == original && session.accepted == nil)
        gate.allowed = true
        #expect(await session.retryOriginalDeletion())
        #expect(session.accepted?.receipt.operationID == original.operationID)
        #expect(await store.dispatches == 1)
    }

    @Test("Restarted native cleanup continues the original receipt without its removed original form")
    func cleanupContinuesOriginalReceiptWithoutReview() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        await store.configure(deferred: true, lostAcknowledgement: false)
        let first = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store,
                source: { space in
                    try await fixture.repository.read(spaceID: space)
                }), now: Date.init, mayDisclose: { true }, onRetired: { _ in }, onContinue: { _ in })
        await first.load(); await first.prepare(replacementSpaceID: nil)
        let original = try #require(first.review)
        #expect(await first.accept())
        #expect(first.accepted?.cleanup == .deferred)
        let resumed = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store,
                source: { space in
                    try await fixture.repository.read(spaceID: space)
                }), now: Date.init, mayDisclose: { true }, onRetired: { _ in }, onContinue: { _ in })
        await resumed.load()
        #expect(resumed.review == nil && resumed.pendingCleanup.map(\.operationID) == [original.operationID])
        #expect(await resumed.retryCleanup(operationID: original.operationID))
        #expect(resumed.accepted?.receipt.operationID == original.operationID && resumed.accepted?.cleanup == .complete)
        #expect(resumed.pendingCleanup.isEmpty)
        #expect(await store.dispatches == 1)
    }

    @Test("A review can be dropped, but not while the result is unknown")
    func cancelReviewDropsOnlyAnOpenReview() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        await store.configure(deferred: false, lostAcknowledgement: true)
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store, source: { try await fixture.repository.read(spaceID: $0) }),
            now: Date.init, mayDisclose: { true }, onRetired: { _ in }, onContinue: { _ in })
        #expect(session.canDisclose)
        await session.load(); await session.prepare(replacementSpaceID: nil)
        session.cancelReview()
        #expect(session.review == nil && !session.failed)
        await session.prepare(replacementSpaceID: nil)
        #expect(!(await session.accept()))
        session.cancelReview()
        #expect(session.review != nil && session.unknown)
    }

    @Test("A deletion that never reached the store is dispatched again when its receipt is absent")
    func retryDispatchesWhenTheReceiptIsAbsent() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        await store.failNextDeleteBeforeSaving()
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store, source: { try await fixture.repository.read(spaceID: $0) }),
            now: Date.init, mayDisclose: { true }, onRetired: { _ in }, onContinue: { _ in })
        await session.load(); await session.prepare(replacementSpaceID: nil)
        #expect(!(await session.accept()))
        #expect(session.unknown && session.accepted == nil)
        #expect(await session.retryOriginalDeletion())
        #expect(session.accepted != nil)
        #expect(await store.dispatches == 2)
    }

    @Test("A review that is stale when it is made fails and is not kept")
    func staleReviewFails() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        await store.makeReviewStale()
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store, source: { try await fixture.repository.read(spaceID: $0) }),
            now: Date.init, mayDisclose: { true }, onRetired: { _ in }, onContinue: { _ in })
        await session.load(); await session.prepare(replacementSpaceID: nil)
        #expect(session.failed && session.review == nil)
    }

    @Test("A failed cleanup keeps the accepted deletion and reports the failure")
    func failedCleanupKeepsTheAcceptedDeletion() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        await store.setCompletion(.fails)
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store, source: { try await fixture.repository.read(spaceID: $0) }),
            now: Date.init, mayDisclose: { true }, onRetired: { _ in }, onContinue: { _ in })
        await session.load(); await session.prepare(replacementSpaceID: nil)
        #expect(!(await session.accept()))
        #expect(session.failed && session.accepted?.cleanup == .deferred && !session.unknown)
    }

    @Test("A cleanup result for another registry is refused and keeps the deferred result")
    func mismatchedCleanupIsRefused() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        await store.setCompletion(.mismatch)
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store, source: { try await fixture.repository.read(spaceID: $0) }),
            now: Date.init, mayDisclose: { true }, onRetired: { _ in }, onContinue: { _ in })
        await session.load(); await session.prepare(replacementSpaceID: nil)
        #expect(!(await session.accept()))
        #expect(session.failed && session.accepted?.cleanup == .deferred)
    }

    @Test("A cloud copy retry fails when the registry cannot be read")
    func cloudRetryFailsOnAnUnreadableRegistry() async throws {
        let fixture = try ExportPresentationFixture()
        let store = DeletionPresentationStore(registry: fixture.registry)
        let session = NativeDataDeletionSession(
            services: .init(
                registry: store, cleanup: store, source: { try await fixture.repository.read(spaceID: $0) }),
            now: Date.init, mayDisclose: { true }, onRetired: { _ in }, onContinue: { _ in })
        await session.load()
        await store.failRegistryReads()
        await session.retryCloudCopy(operationID: UUID())
        #expect(session.failed)
    }
}

@MainActor private final class DeletionDisclosureGate { var allowed = true }

actor DeletionPresentationStore: NativeLocalDataRegistry, NativeLocalDeletionRecoveryStore {
    private let registry: ExportPresentationRegistry
    private(set) var dispatches = 0
    private var receipt: NativeLocalBookDeletionReceipt?
    private var cleanupDeferred = false
    private var loseNextAcknowledgement = false
    private var foreignResult = false
    private var failNextDeleteBeforeReceipt = false
    private var staleReview = false
    private var failReads = false
    private var completion = Completion.normal
    enum Completion { case normal, fails, mismatch }
    func returnForeignResult() { foreignResult = true }
    func failNextDeleteBeforeSaving() { failNextDeleteBeforeReceipt = true }
    func makeReviewStale() { staleReview = true }
    func failRegistryReads() { failReads = true }
    func setCompletion(_ value: Completion) { completion = value }
    func configure(deferred: Bool, lostAcknowledgement: Bool) {
        cleanupDeferred = deferred; loseNextAcknowledgement = lostAcknowledgement
    }
    init(registry: ExportPresentationRegistry) { self.registry = registry }
    func read() async throws -> NativeLocalRegistryRead {
        if failReads { throw ExportPresentationFailure.unavailable }
        return await registry.read()
    }
    func prepareDeletion(
        source: CalculationReadBasis, replacementSpaceID: SpaceID?
    ) async throws -> NativeReviewedLocalBookDeletion {
        guard replacementSpaceID == nil else { throw ExportPresentationFailure.unavailable }
        if staleReview {
            let current = await registry.read()
            try await registry.publish(
                .init(
                    basis: .init(
                        storeID: current.basis.storeID, principal: current.basis.principal,
                        revision: current.basis.revision.advanced()),
                    books: current.books, selectedSpaceID: current.selectedSpaceID))
        }
        return try await .init(registry: registry.read(), source: source, replacement: nil)
    }
    func delete(
        _ review: NativeReviewedLocalBookDeletion, at instant: Date
    ) async throws -> NativeLocalBookDeletionAcceptance {
        dispatches += 1
        if failNextDeleteBeforeReceipt {
            failNextDeleteBeforeReceipt = false
            throw ExportPresentationFailure.unavailable
        }
        let current = await registry.read()
        guard current == review.registry, receipt == nil else { throw DomainValidationError.conflict }
        let saved = try NativeLocalBookDeletionReceipt(
            operationID: review.operationID, canonicalDigest: Data(repeating: 7, count: 32),
            deletedSpaceID: review.source.spaceID, deletedStoreID: review.source.storeID,
            deletedDirectoryID: nil, replacementSpaceID: nil, acceptedAt: instant)
        let next = try NativeLocalRegistryRead(
            basis: .init(
                storeID: current.basis.storeID, principal: current.basis.principal,
                revision: current.basis.revision.advanced()), books: [], selectedSpaceID: nil)
        receipt = saved; await registry.publish(next)
        if loseNextAcknowledgement { loseNextAcknowledgement = false; throw ExportPresentationFailure.unavailable }
        let delivered =
            try foreignResult
            ? NativeLocalRegistryRead(
                basis: .init(storeID: UUID(), principal: .init(), revision: next.basis.revision),
                books: [], selectedSpaceID: nil) : next
        return .init(receipt: saved, registry: delivered, cleanup: cleanupDeferred ? .deferred : .complete)
    }
    func deletionReceipt(operationID: UUID) -> NativeLocalBookDeletionReceipt? {
        receipt?.operationID == operationID ? receipt : nil
    }
    func pendingDeletionCleanup() -> [NativeLocalBookDeletionReceipt] {
        if let receipt, cleanupDeferred { return [receipt] }
        return []
    }
    func completeDeletion(
        _ accepted: NativeLocalBookDeletionAcceptance
    ) throws -> NativeLocalBookDeletionAcceptance {
        switch completion {
        case .normal: return accepted
        case .fails: throw ExportPresentationFailure.unavailable
        case .mismatch:
            let other = try NativeLocalRegistryRead(
                basis: .init(
                    storeID: accepted.registry.basis.storeID, principal: accepted.registry.basis.principal,
                    revision: accepted.registry.basis.revision.advanced()),
                books: [], selectedSpaceID: nil)
            return .init(receipt: accepted.receipt, registry: other, cleanup: .complete)
        }
    }
    func retryDeletionCleanup(
        operationID: UUID, expected: NativeLocalRegistryBasis
    ) async throws -> NativeLocalBookDeletionAcceptance {
        let current = await registry.read()
        guard let receipt, receipt.operationID == operationID, current.basis == expected else {
            throw DomainValidationError.conflict
        }
        cleanupDeferred = false
        return .init(receipt: receipt, registry: current, cleanup: .complete)
    }
    func restore(_ review: NativeReviewedLocalRestore, at instant: Date) throws -> NativeLocalRestoreAcceptance {
        throw ExportPresentationFailure.unavailable
    }
    func lookup(operationID: UUID) -> NativeLocalRestoreLookup? { nil }
    func importedSources(spaceID: SpaceID) -> [NativeDataOriginalSource] { [] }
    func prepareSelection(spaceID: SpaceID, source: CalculationReadBasis) throws -> NativeReviewedLocalBookSelection {
        throw ExportPresentationFailure.unavailable
    }
    func select(
        _ review: NativeReviewedLocalBookSelection, at instant: Date
    ) throws -> NativeLocalBookSelectionAcceptance { throw ExportPresentationFailure.unavailable }
    func selectionReceipt(operationID: UUID) -> NativeLocalBookSelectionReceipt? { nil }
    func prepareCreation(name: String) throws -> NativeReviewedLocalBookCreation {
        throw ExportPresentationFailure.unavailable
    }
    func create(
        _ review: NativeReviewedLocalBookCreation, at instant: Date
    ) throws -> NativeLocalBookCreationAcceptance {
        throw ExportPresentationFailure.unavailable
    }
    func creationReceipt(operationID: UUID) -> NativeLocalBookCreationLookup? { nil }
}

extension DeletionPresentationStore: NativeDataDeletionCompleting {}
