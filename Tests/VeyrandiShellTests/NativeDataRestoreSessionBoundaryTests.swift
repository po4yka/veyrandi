import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
@Suite("Restore boundaries: locks, the original receipt, access changes, and the retained original")
struct NativeDataRestoreSessionBoundaryTests {
    @Test func aLockedAppNeitherListsNorOpensABackup() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let gate = RestoreBoundaryGate()
        gate.permitted = false
        let session = fixture.session(mayDisclose: { gate.permitted })
        #expect(!session.canDisclose)
        await session.load()
        #expect(session.pending.isEmpty && !session.failed)
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Locked copy")
        #expect(session.review == nil && !session.hasOriginalPreparation)
        #expect(await fixture.store.retained == nil)
        #expect(await session.accept() == false)
        #expect(await session.discard() == false)
    }

    @Test func aLockDuringTheListReadPublishesNoRestores() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let gate = RestoreBoundaryGate()
        let session = fixture.session(mayDisclose: { gate.permitted })
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        await fixture.store.onNextPendingRead { gate.permitted = false }
        await session.load()
        #expect(session.failed && session.pending.isEmpty)
    }

    @Test func discardRemovesTheListedOriginal() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let session = fixture.session()
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        let review = try #require(session.review)
        await session.load()
        #expect(session.pending.map(\.identity.operationID) == [review.operationID])
        #expect(await session.discard())
        #expect(session.review == nil && session.intent == nil && session.pending.isEmpty)
        #expect(await fixture.store.retained == nil)
        #expect(await fixture.store.executions == 0)
        #expect(await session.discard() == false)
    }

    @Test func aLockWhileThePreparationIsInspectedRetainsNothing() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let gate = RestoreBoundaryGate()
        let session = fixture.session(mayDisclose: { gate.permitted })
        await fixture.store.onNextInspection { gate.permitted = false }
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        #expect(session.failed && session.review == nil && session.intent == nil)
        #expect(await fixture.store.retained == nil)
    }

    @Test func anInvalidRecoveryCodeOpensNothing() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let session = fixture.session()
        await session.prepare(atURL: fixture.url, recoveryText: "not a recovery code", name: "Private copy")
        #expect(session.failed && session.review == nil)
        let resumed = fixture.session()
        await resumed.resume(operationID: UUID(), recoveryText: "not a recovery code")
        #expect(resumed.failed && resumed.review == nil)
        #expect(await fixture.store.retained == nil)
    }
}

extension NativeDataRestoreSessionBoundaryTests {
    @Test func anEmptyRegistryRestoresUnderItsOwnBasis() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let empty = try NativeLocalRegistryRead(
            basis: .init(storeID: UUID(), principal: fixture.principal, revision: .initial), books: [],
            selectedSpaceID: nil)
        await fixture.registry.publish(empty)
        let session = fixture.session()
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "First copy")
        let review = try #require(session.review)
        #expect(review.authority == .emptyRegistry(empty.basis))
        #expect(review.destinations.map(\.book.name) == ["First copy"])
        #expect(await session.accept())
        #expect(session.accepted?.receipt.operationID == review.operationID)
    }

    @Test func eachBookOfAMultiBookBackupGetsANumberedName() async throws {
        let fixture = try await RestoreBoundaryFixture.make(books: 2)
        let session = fixture.session()
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Copy")
        let review = try #require(session.review)
        #expect(review.destinations.map(\.book.name) == ["Copy 1", "Copy 2"])
    }

    @Test func checkingWithoutAReceiptKeepsTheReviewAndReportsIt() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let session = fixture.session()
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        let review = try #require(session.review)
        await session.checkOriginalResult()
        #expect(session.failed && session.accepted == nil && session.review == review)
        #expect(await fixture.store.executions == 0)
    }

    @Test func aLostAcknowledgementResolvesFromTheOriginalReceipt() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        await fixture.store.setOutcome(.loseAcknowledgement)
        let session = fixture.session()
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        let review = try #require(session.review)
        #expect(await session.accept() == false)
        #expect(session.unknown && session.failed && session.accepted == nil)
        await session.checkOriginalResult()
        #expect(session.accepted?.receipt.operationID == review.operationID)
        #expect(session.accepted?.registry == (await fixture.registry.read()))
        #expect(!session.unknown && !session.failed)
        #expect(await fixture.store.executions == 1)
    }

    @Test func aRetryThatFindsNoIntentAfterALostAnswerKeepsTheOutcomeUnknown() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        await fixture.store.setOutcome(.loseAcknowledgement)
        let session = fixture.session()
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        #expect(await session.accept() == false)
        #expect(session.unknown)
        await fixture.store.setOutcome(.reject)
        #expect(await session.accept() == false)
        #expect(session.unknown && session.failed)
        await session.checkOriginalResult()
        #expect(!session.unknown && session.accepted != nil)
    }

    @Test func aRejectedRestoreIsAKnownFailure() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        await fixture.store.setOutcome(.reject)
        let session = fixture.session()
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        #expect(await session.accept() == false)
        #expect(session.failed && !session.unknown && session.accepted == nil)
    }

    @Test func aLockDuringTheRestoreLeavesItsOutcomeUnknown() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let gate = RestoreBoundaryGate()
        let session = fixture.session(mayDisclose: { gate.permitted })
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        await fixture.store.onNextExecution { gate.permitted = false }
        #expect(await session.accept() == false)
        #expect(session.unknown && session.failed && session.accepted == nil)
        #expect(await fixture.store.executions == 1)
    }
}

extension NativeDataRestoreSessionBoundaryTests {
    @Test func aChangedRegistryOrSourceAccessStopsTheRestoreBeforeExecution() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let session = fixture.session()
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        try await fixture.source.repository.changeAccess()
        #expect(await session.accept() == false)
        #expect(session.failed && !session.unknown)
        let other = try await RestoreBoundaryFixture.make()
        let moved = other.session()
        await moved.prepare(atURL: other.url, recoveryText: other.code.displayText, name: "Private copy")
        let current = await other.registry.read()
        await other.registry.publish(
            try .init(
                basis: .init(storeID: UUID(), principal: current.basis.principal, revision: current.basis.revision),
                books: current.books, selectedSpaceID: current.selectedSpaceID))
        #expect(await moved.accept() == false)
        #expect(moved.failed && !moved.unknown)
        #expect(await fixture.store.executions == 0)
        #expect(await other.store.executions == 0)
    }

    @Test func aLockDuringTheAccessCheckStopsTheRestoreBeforeExecution() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let gate = RestoreBoundaryGate()
        let session = fixture.session(mayDisclose: { gate.permitted })
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        await fixture.source.repository.onNextRead { await MainActor.run { gate.permitted = false } }
        #expect(await session.accept() == false)
        #expect(session.failed && session.accepted == nil)
        #expect(await fixture.store.executions == 0)
    }

    @Test func aRestoredBookThatLeftTheRegistryCannotOpen() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let opened = RestoreBoundaryCallbacks()
        let session = fixture.session(onAccepted: { opened.values.append($0) })
        await session.openAccepted()
        #expect(!session.failed && opened.values.isEmpty)
        let before = await fixture.registry.read()
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        #expect(await session.accept())
        let accepted = try #require(session.accepted)
        await fixture.registry.publish(before)
        await session.openAccepted()
        #expect(session.failed && opened.values.isEmpty && session.accepted == accepted)
    }

    @Test func aFailedRenameOfTheReplacedSpaceStillOpensTheRestoreAndReportsIt() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let opened = RestoreBoundaryCallbacks()
        let session = fixture.session(onAccepted: { opened.values.append($0) })
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        #expect(await session.accept())
        session.replacing = (fixture.source.book.spaceID, "Earlier copy")
        await session.openAccepted()
        #expect(opened.values.count == 1 && session.failed)
    }

    @Test func aRenameOfTheReplacedSpaceClearsItAndOpensTheRestore() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        await fixture.registry.allowRenames()
        let opened = RestoreBoundaryCallbacks()
        let session = fixture.session(onAccepted: { opened.values.append($0) })
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        #expect(await session.accept())
        session.replacing = (fixture.source.book.spaceID, "Earlier copy")
        await session.openAccepted()
        #expect(opened.values.count == 1 && !session.failed && session.replacing == nil)
    }

    @Test func aCancelledPreparationLeavesNothingAccepted() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let session = fixture.session()
        let url = fixture.url, text = fixture.code.displayText
        let task = Task { await session.prepare(atURL: url, recoveryText: text, name: "Private copy") }
        task.cancel()
        await task.value
        #expect(session.accepted == nil)
        #expect(await fixture.store.executions == 0)
        #expect(!session.isBusy)
        #expect(!session.failed)
    }

    @Test func aCancelledResumeLeavesNothingAccepted() async throws {
        let fixture = try await RestoreBoundaryFixture.make()
        let first = fixture.session()
        await first.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        let operation = try #require(first.review?.operationID)
        let resumed = fixture.session()
        let text = fixture.code.displayText
        let task = Task { await resumed.resume(operationID: operation, recoveryText: text) }
        task.cancel()
        await task.value
        #expect(resumed.accepted == nil)
        #expect(await fixture.store.executions == 0)
        #expect(!resumed.isBusy)
        #expect(!resumed.failed)
    }
}

extension NativeDataRestoreSessionBoundaryTests {
    private func acceptedKeepingSelection(
        _ opening: RestoreBoundaryRegistry.Opening
    ) async throws -> RestoreBoundaryOpening {
        let fixture = try await RestoreBoundaryFixture.make()
        await fixture.store.setOutcome(.acceptKeepingSelection)
        await fixture.registry.setOpening(opening)
        let opened = RestoreBoundaryCallbacks()
        let session = fixture.session(onAccepted: { opened.values.append($0) })
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Private copy")
        #expect(await session.accept())
        let destination = try #require(session.accepted?.receipt.destinations.first?.book)
        #expect(session.accepted?.registry.selectedSpaceID == fixture.source.book.spaceID)
        await session.openAccepted()
        #expect(session.failed && opened.values.isEmpty)
        return .init(fixture: fixture, session: session, opened: opened, destination: destination)
    }

    @Test func aFailedOpeningRetriesTheSameReviewedSelection() async throws {
        let opening = try await acceptedKeepingSelection(.failBeforeSelecting)
        let fixture = opening.fixture, session = opening.session
        let opened = opening.opened, destination = opening.destination
        await session.openAccepted()
        #expect(!session.failed)
        #expect(opened.values.map(\.selectedSpaceID) == [destination.spaceID])
        #expect(session.accepted?.registry.selectedSpaceID == destination.spaceID)
        let attempts = await fixture.registry.selectionAttempts
        #expect(attempts.count == 2 && Set(attempts).count == 1)
    }

    @Test func aLostOpeningAcknowledgementResolvesFromItsAcceptedSelection() async throws {
        let opening = try await acceptedKeepingSelection(.loseAcknowledgement)
        let fixture = opening.fixture, session = opening.session
        let opened = opening.opened, destination = opening.destination
        #expect(await fixture.registry.read().selectedSpaceID == destination.spaceID)
        await session.openAccepted()
        let selected = await fixture.registry.read()
        #expect(!session.failed && opened.values == [selected])
        let attempts = await fixture.registry.selectionAttempts
        #expect(attempts.count == 2 && Set(attempts).count == 1)
    }

    @Test func aRegistryChangeAfterALostOpeningCannotReuseThatSelection() async throws {
        let opening = try await acceptedKeepingSelection(.loseAcknowledgement)
        let fixture = opening.fixture, session = opening.session, opened = opening.opened
        try await fixture.registry.advance()
        await session.openAccepted()
        #expect(session.failed && opened.values.isEmpty)
        #expect(await fixture.registry.selectionAttempts.count == 1)
    }
}

@MainActor
private struct RestoreBoundaryOpening {
    let fixture: RestoreBoundaryFixture
    let session: NativeDataRestoreSession
    let opened: RestoreBoundaryCallbacks
    let destination: NativeLocalBook
}

@MainActor private final class RestoreBoundaryGate { var permitted = true }

@MainActor private final class RestoreBoundaryCallbacks { var values: [NativeLocalRegistryRead] = [] }

private struct RestoreBoundaryFixture {
    let source: ExportPresentationFixture
    let registry: RestoreBoundaryRegistry
    let store: RestoreBoundaryStore
    let archive: NativeDataArchive
    let principal: EntityID<LocalIdentity>
    let code: NativeBackupRecoveryCode
    let url = URL(fileURLWithPath: "/SyntheticRestoreBoundary.backup")

    static func make(books: Int = 1) async throws -> Self {
        let source = try ExportPresentationFixture()
        let current = await source.registry.read()
        let registry = RestoreBoundaryRegistry(current)
        var snapshots = source.archive.books
        for _ in 1..<books { snapshots.append(try extraBook(principal: current.basis.principal)) }
        let archive = try NativeDataArchive(
            capturedAt: source.archive.capturedAt, books: snapshots, preferences: source.archive.preferences,
            evidence: .init(
                protectedRestores: source.archive.protectedRestores, deliveryHistory: source.archive.deliveryHistory))
        return .init(
            source: source, registry: registry, store: .init(registry: registry), archive: archive,
            principal: current.basis.principal, code: try .init(keyMaterial: Data(repeating: 7, count: 32)))
    }

    private static func extraBook(principal: EntityID<LocalIdentity>) throws -> NativeDataBookSnapshot {
        let space = SpaceID()
        let read = try FinancialEngineRead(
            ledger: .init(spaceID: space),
            basis: .init(
                spaceID: space, principal: principal, storeID: UUID(), storeGeneration: .initial,
                accessRevision: .init(spaceID: space, generation: .initial)))
        return try .init(
            source: read, connectors: .init(basis: read.basis, connections: [], receipts: []),
            inputs: .init(
                drafts: [], analysis: [], commandReviews: [], planningDrafts: [],
                local: .init(cancelledCommands: [], overview: .fresh(for: read))))
    }

    @MainActor func session(
        mayDisclose: @escaping @MainActor () -> Bool = { true },
        onAccepted: @escaping @MainActor (NativeLocalRegistryRead) async -> Void = { _ in }
    ) -> NativeDataRestoreSession {
        let encoder = ExportControlledEncoder(archive: archive)
        let protection = ExportControlledProtection()
        let repository = source.repository
        return .init(
            services: .init(
                registry: registry, store: store,
                preparation: .init(files: RestoreBoundaryFile(), encoder: encoder, protection: protection),
                recovery: .init(
                    store: store, encoding: RestoreBoundaryContext(), archives: encoder, backup: protection,
                    protection: RestoreBoundaryCipher()),
                source: { id in try await repository.read(spaceID: id) }),
            now: Date.init, mayDisclose: mayDisclose, onAccepted: onAccepted)
    }
}

private enum RestoreBoundaryFailure: Error { case unavailable }

private struct RestoreBoundaryFile: NativeBackupFileReading {
    func read(atURL url: URL) -> Data { Data("Synthetic restore boundary bytes".utf8) }
}

private struct RestoreBoundaryContext: NativeLocalRestoreIntentEncoding {
    func encode(_ review: NativeReviewedLocalRestore) -> Data { Data("Controlled review context".utf8) }
    func digest(_ review: NativeReviewedLocalRestore) -> Data { Data(repeating: 9, count: 32) }
    func decode(_ bytes: Data, archive: NativeDataArchive) throws -> NativeReviewedLocalRestore {
        throw RestoreBoundaryFailure.unavailable
    }
}

private struct RestoreBoundaryCipher: NativeRestoreIntentProtection {
    func seal(
        _ plaintext: Data, identity: NativeRestoreIntentIdentity, recoveryCode: NativeBackupRecoveryCode
    ) -> Data { plaintext }
    func open(
        _ ciphertext: Data, identity: NativeRestoreIntentIdentity, recoveryCode: NativeBackupRecoveryCode
    ) -> Data { ciphertext }
}

private actor RestoreBoundaryRegistry: NativeLocalDataRegistry {
    enum Opening { case select, failBeforeSelecting, loseAcknowledgement }
    private var value: NativeLocalRegistryRead
    private var receipts: [UUID: NativeLocalRestoreReceipt] = [:]
    private var selections: [UUID: NativeLocalBookSelectionAcceptance] = [:]
    private var opening = Opening.select
    private(set) var selectionAttempts: [UUID] = []
    private var renames = false
    func allowRenames() { renames = true }
    func rename(
        spaceID: SpaceID, to name: String, from registry: NativeLocalRegistryRead
    ) throws -> NativeLocalRegistryRead {
        guard renames else { throw DomainValidationError.scopeMismatch }
        value = try .init(
            basis: .init(
                storeID: registry.basis.storeID, principal: registry.basis.principal,
                revision: registry.basis.revision.advanced()),
            books: registry.books, selectedSpaceID: registry.selectedSpaceID)
        return value
    }
    init(_ value: NativeLocalRegistryRead) { self.value = value }
    func publish(_ read: NativeLocalRegistryRead) { value = read }
    func record(_ receipt: NativeLocalRestoreReceipt) { receipts[receipt.operationID] = receipt }
    func setOpening(_ next: Opening) { opening = next }
    func advance() throws {
        value = try .init(
            basis: .init(
                storeID: value.basis.storeID, principal: value.basis.principal,
                revision: value.basis.revision.advanced()),
            books: value.books, selectedSpaceID: value.selectedSpaceID)
    }
    func read() -> NativeLocalRegistryRead { value }
    func lookup(operationID: UUID) -> NativeLocalRestoreLookup? { receipts[operationID].map { .accepted($0) } }
    func restore(_ review: NativeReviewedLocalRestore, at instant: Date) throws -> NativeLocalRestoreAcceptance {
        throw RestoreBoundaryFailure.unavailable
    }
    func importedSources(spaceID: SpaceID) -> [NativeDataOriginalSource] { [] }
    func prepareSelection(spaceID: SpaceID, source: CalculationReadBasis) throws -> NativeReviewedLocalBookSelection {
        guard let book = value.books.first(where: { $0.spaceID == spaceID }) else {
            throw DomainValidationError.scopeMismatch
        }
        let target = try CalculationReadBasis(
            spaceID: spaceID, principal: value.basis.principal, storeID: book.storeID, storeGeneration: .initial,
            accessRevision: .init(spaceID: spaceID, generation: .initial))
        return try .init(registry: value, source: source, target: target)
    }
    func select(
        _ review: NativeReviewedLocalBookSelection, at instant: Date
    ) throws -> NativeLocalBookSelectionAcceptance {
        selectionAttempts.append(review.operationID)
        if let accepted = selections[review.operationID] { return accepted }
        let mode = opening
        opening = .select
        guard mode != .failBeforeSelecting else { throw RestoreBoundaryFailure.unavailable }
        guard review.registry == value else { throw DomainValidationError.conflict }
        value = try .init(
            basis: .init(
                storeID: value.basis.storeID, principal: value.basis.principal,
                revision: value.basis.revision.advanced()),
            books: value.books, selectedSpaceID: review.target.spaceID)
        let accepted = NativeLocalBookSelectionAcceptance(
            receipt: try .init(
                operationID: review.operationID, canonicalDigest: Data(repeating: 4, count: 32),
                sourceSpaceID: review.source.spaceID, targetSpaceID: review.target.spaceID, acceptedAt: instant),
            registry: value)
        selections[review.operationID] = accepted
        if mode == .loseAcknowledgement { throw RestoreBoundaryFailure.unavailable }
        return accepted
    }
    func selectionReceipt(operationID: UUID) -> NativeLocalBookSelectionReceipt? { nil }
    func prepareDeletion(
        source: CalculationReadBasis, replacementSpaceID: SpaceID?
    ) throws -> NativeReviewedLocalBookDeletion { throw RestoreBoundaryFailure.unavailable }
    func delete(
        _ review: NativeReviewedLocalBookDeletion, at instant: Date
    ) throws -> NativeLocalBookDeletionAcceptance { throw RestoreBoundaryFailure.unavailable }
    func deletionReceipt(operationID: UUID) -> NativeLocalBookDeletionReceipt? { nil }
    func prepareCreation(name: String) throws -> NativeReviewedLocalBookCreation {
        throw RestoreBoundaryFailure.unavailable
    }
    func create(
        _ review: NativeReviewedLocalBookCreation, at instant: Date
    ) throws -> NativeLocalBookCreationAcceptance { throw RestoreBoundaryFailure.unavailable }
    func creationReceipt(operationID: UUID) -> NativeLocalBookCreationLookup? { nil }
}

private actor RestoreBoundaryStore: NativeLocalRestoreRecoveryStore {
    enum Outcome { case accept, acceptKeepingSelection, loseAcknowledgement, reject }
    private let registry: RestoreBoundaryRegistry
    private(set) var retained: NativeProtectedLocalRestore?
    private(set) var executions = 0
    private var outcome = Outcome.accept
    private var beforePending: (@MainActor @Sendable () -> Void)?
    private var beforeInspection: (@MainActor @Sendable () -> Void)?
    private var duringExecution: (@MainActor @Sendable () -> Void)?
    init(registry: RestoreBoundaryRegistry) { self.registry = registry }
    func setOutcome(_ value: Outcome) { outcome = value }
    func onNextPendingRead(_ action: @escaping @MainActor @Sendable () -> Void) { beforePending = action }
    func onNextInspection(_ action: @escaping @MainActor @Sendable () -> Void) { beforeInspection = action }
    func onNextExecution(_ action: @escaping @MainActor @Sendable () -> Void) { duringExecution = action }
    func inspectRestorePreparation(
        _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
    ) async -> NativeLocalRestorePreparationLookup {
        if let action = beforeInspection { beforeInspection = nil; await action() }
        return retained.map(NativeLocalRestorePreparationLookup.pending) ?? .absent
    }
    func retain(_ intent: NativeProtectedLocalRestore, review: NativeReviewedLocalRestore) { retained = intent }
    func pendingRestores() async -> [NativeProtectedLocalRestore] {
        if let action = beforePending { beforePending = nil; await action() }
        return retained.map { [$0] } ?? []
    }
    func pendingRestore(operationID: UUID) -> NativeProtectedLocalRestore? { retained }
    func executeRetained(
        _ review: NativeReviewedLocalRestore, intent: NativeProtectedLocalRestore, at instant: Date
    ) async throws -> NativeLocalRestoreAcceptance {
        executions += 1
        if let action = duringExecution { duringExecution = nil; await action() }
        guard outcome != .reject else { throw DomainValidationError.conflict }
        let receipt = try NativeLocalRestoreReceipt(
            operationID: review.operationID, canonicalDigest: intent.canonicalDigest, acceptedAt: instant,
            destinations: review.destinations)
        let next = try NativeLocalRegistryRead(
            basis: .init(
                storeID: review.registry.basis.storeID, principal: review.registry.basis.principal,
                revision: review.registry.basis.revision.advanced()),
            books: review.registry.books + review.destinations.map(\.book),
            selectedSpaceID: outcome == .acceptKeepingSelection
                ? review.registry.selectedSpaceID : review.destinations.first?.book.spaceID)
        await registry.publish(next)
        await registry.record(receipt)
        retained = nil
        if outcome == .loseAcknowledgement { throw RestoreBoundaryFailure.unavailable }
        return .init(receipt: receipt, registry: next)
    }
    func abandonRestore(
        _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
    ) -> NativeLocalRestoreLookup? {
        retained = nil
        return nil
    }
    func restoreResults() -> [NativeLocalRestoreLookup] { [] }
}
