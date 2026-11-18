import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Aggregate deletion cleanup: owned files and delivery keys under the original receipt")
struct NativeAggregateDeletionCleanupTests {
    @Test func completionIsCompleteOnlyWhenFilesAndKeysAreBothRetired() async throws {
        let fixture = try await AggregateCleanupFixture.make()
        let accepted = try await fixture.accept()
        let complete = try await fixture.aggregate.completeDeletion(accepted)
        #expect(complete.cleanup == .complete)
        #expect(complete.receipt == accepted.receipt && complete.registry == accepted.registry)
        await fixture.files.setPending([accepted.receipt])
        #expect(try await fixture.aggregate.completeDeletion(accepted).cleanup == .deferred)
        await fixture.files.setPending([])
        await fixture.keys.setResult(.deferred)
        #expect(try await fixture.aggregate.completeDeletion(accepted).cleanup == .deferred)
        let operation = accepted.receipt.operationID
        #expect(await fixture.keys.retired == [operation, operation, operation])
    }

    @Test func completionRejectsAStaleRegistryOrAnotherReceiptBeforeKeyRetirement() async throws {
        let fixture = try await AggregateCleanupFixture.make()
        let accepted = try await fixture.accept()
        let unknown = try NativeLocalBookDeletionAcceptance(
            receipt: AggregateCleanupFixture.receipt(UUID()), registry: accepted.registry, cleanup: .deferred)
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await fixture.aggregate.completeDeletion(unknown)
        }
        let changed = NativeLocalBookDeletionAcceptance(
            receipt: try AggregateCleanupFixture.receipt(accepted.receipt.operationID, digest: 4),
            registry: accepted.registry, cleanup: .deferred)
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await fixture.aggregate.completeDeletion(changed)
        }
        try await fixture.registry.advance()
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await fixture.aggregate.completeDeletion(accepted)
        }
        #expect(await fixture.keys.retired.isEmpty)
    }

    @Test func completionRejectsARegistryThatChangesWhileKeysAreRetired() async throws {
        let fixture = try await AggregateCleanupFixture.make()
        let accepted = try await fixture.accept()
        await fixture.keys.changeRegistryWhileWorking()
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await fixture.aggregate.completeDeletion(accepted)
        }
        #expect(await fixture.keys.retired == [accepted.receipt.operationID])
    }
}

extension NativeAggregateDeletionCleanupTests {
    @Test func pendingCleanupJoinsFileAndKeyWorkOnceInOperationOrder() async throws {
        let fixture = try await AggregateCleanupFixture.make()
        let first = try AggregateCleanupFixture.receipt(
            #require(UUID(uuidString: "00000000-0000-0000-0000-000000000001")))
        let second = try AggregateCleanupFixture.receipt(
            #require(UUID(uuidString: "00000000-0000-0000-0000-000000000002")))
        await fixture.registry.record(first)
        await fixture.registry.record(second)
        await fixture.files.setPending([second])
        await fixture.keys.setPending([first.operationID, second.operationID])
        #expect(try await fixture.aggregate.pendingDeletionCleanup() == [first, second])
        await fixture.files.setPending([])
        await fixture.keys.setPending([])
        #expect(try await fixture.aggregate.pendingDeletionCleanup().isEmpty)
    }

    /// A key cleanup without a receipt has no retry. It does not hide the cleanups that have one.
    @Test func pendingKeyCleanupWithoutItsOriginalReceiptLeavesTheOtherCleanups() async throws {
        let fixture = try await AggregateCleanupFixture.make()
        await fixture.keys.setPending([UUID()])
        #expect(try await fixture.aggregate.pendingDeletionCleanup().isEmpty)
        let known = try AggregateCleanupFixture.receipt(UUID())
        await fixture.registry.record(known)
        await fixture.keys.setPending([UUID(), known.operationID])
        #expect(try await fixture.aggregate.pendingDeletionCleanup() == [known])
    }

    @Test func pendingCleanupRejectsARegistryThatChangesDuringTheRead() async throws {
        let fixture = try await AggregateCleanupFixture.make()
        let accepted = try await fixture.accept()
        await fixture.files.setPending([accepted.receipt])
        await fixture.keys.changeRegistryWhileWorking()
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await fixture.aggregate.pendingDeletionCleanup()
        }
    }
}

extension NativeAggregateDeletionCleanupTests {
    @Test func retryIsCompleteOnlyWhenFilesAndKeysAreBothRetired() async throws {
        let fixture = try await AggregateCleanupFixture.make()
        let accepted = try await fixture.accept()
        let operation = accepted.receipt.operationID, basis = accepted.registry.basis
        let complete = try await fixture.aggregate.retryDeletionCleanup(operationID: operation, expected: basis)
        #expect(complete.cleanup == .complete && complete.receipt == accepted.receipt)
        #expect(complete.registry == accepted.registry)
        await fixture.files.setRetryCleanup(.deferred)
        #expect(
            try await fixture.aggregate.retryDeletionCleanup(operationID: operation, expected: basis).cleanup
                == .deferred)
        await fixture.files.setRetryCleanup(.complete)
        await fixture.keys.setResult(.deferred)
        #expect(
            try await fixture.aggregate.retryDeletionCleanup(operationID: operation, expected: basis).cleanup
                == .deferred)
        #expect(await fixture.files.retries == [operation, operation, operation])
    }

    @Test func retryRejectsAStaleBasisOrAnUnknownOperationBeforeTouchingFiles() async throws {
        let fixture = try await AggregateCleanupFixture.make()
        let accepted = try await fixture.accept()
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await fixture.aggregate.retryDeletionCleanup(operationID: UUID(), expected: accepted.registry.basis)
        }
        try await fixture.registry.advance()
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await fixture.aggregate.retryDeletionCleanup(
                operationID: accepted.receipt.operationID, expected: accepted.registry.basis)
        }
        #expect(await fixture.files.retries.isEmpty)
        #expect(await fixture.keys.retired.isEmpty)
    }

    @Test func retryRejectsAFileResultForAnotherReceiptBeforeKeyRetirement() async throws {
        let fixture = try await AggregateCleanupFixture.make()
        let accepted = try await fixture.accept()
        await fixture.files.returnReceipt(try AggregateCleanupFixture.receipt(accepted.receipt.operationID, digest: 5))
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await fixture.aggregate.retryDeletionCleanup(
                operationID: accepted.receipt.operationID, expected: accepted.registry.basis)
        }
        #expect(await fixture.keys.retired.isEmpty)
    }

    @Test func retryRejectsARegistryThatChangesWhileKeysAreRetired() async throws {
        let fixture = try await AggregateCleanupFixture.make()
        let accepted = try await fixture.accept()
        await fixture.keys.changeRegistryWhileWorking()
        await #expect(throws: DomainValidationError.conflict) {
            _ = try await fixture.aggregate.retryDeletionCleanup(
                operationID: accepted.receipt.operationID, expected: accepted.registry.basis)
        }
        #expect(await fixture.keys.retired == [accepted.receipt.operationID])
    }
}

private enum AggregateCleanupFailure: Error { case unused }

/// One empty synthetic registry with controlled file and key cleanup. Disk and keychain behavior has adapter tests.
private struct AggregateCleanupFixture {
    let registry: AggregateCleanupRegistry
    let files: AggregateCleanupFiles
    let keys: AggregateCleanupKeys
    let aggregate: NativeDataAggregateDeletionRecovery

    static func make() async throws -> Self {
        let registry = try AggregateCleanupRegistry(
            .init(
                basis: .init(storeID: UUID(), principal: .init(), revision: .initial), books: [],
                selectedSpaceID: nil))
        let files = AggregateCleanupFiles(registry: registry)
        let keys = AggregateCleanupKeys(registry: registry)
        return .init(
            registry: registry, files: files, keys: keys,
            aggregate: .init(registry: registry, files: files, deliveries: keys))
    }

    static func receipt(_ operationID: UUID, digest: UInt8 = 7) throws -> NativeLocalBookDeletionReceipt {
        try .init(
            operationID: operationID, canonicalDigest: Data(repeating: digest, count: 32), deletedSpaceID: .init(),
            deletedStoreID: UUID(), deletedDirectoryID: nil, replacementSpaceID: nil,
            acceptedAt: Date(timeIntervalSince1970: 1_790_208_000))
    }

    /// Records an original deletion receipt in the registry, as an accepted deletion does.
    func accept() async throws -> NativeLocalBookDeletionAcceptance {
        let receipt = try Self.receipt(UUID())
        await registry.record(receipt)
        return .init(receipt: receipt, registry: await registry.read(), cleanup: .deferred)
    }
}

private actor AggregateCleanupRegistry: NativeLocalDataRegistry {
    private var value: NativeLocalRegistryRead
    private var receipts: [UUID: NativeLocalBookDeletionReceipt] = [:]
    init(_ value: NativeLocalRegistryRead) throws { self.value = value }
    func record(_ receipt: NativeLocalBookDeletionReceipt) { receipts[receipt.operationID] = receipt }
    func advance() throws {
        value = try .init(
            basis: .init(
                storeID: value.basis.storeID, principal: value.basis.principal,
                revision: value.basis.revision.advanced()),
            books: value.books, selectedSpaceID: value.selectedSpaceID)
    }
    func read() -> NativeLocalRegistryRead { value }
    func deletionReceipt(operationID: UUID) -> NativeLocalBookDeletionReceipt? { receipts[operationID] }
    func restore(_ review: NativeReviewedLocalRestore, at instant: Date) throws -> NativeLocalRestoreAcceptance {
        throw AggregateCleanupFailure.unused
    }
    func lookup(operationID: UUID) -> NativeLocalRestoreLookup? { nil }
    func importedSources(spaceID: SpaceID) -> [NativeDataOriginalSource] { [] }
    func prepareSelection(spaceID: SpaceID, source: CalculationReadBasis) throws -> NativeReviewedLocalBookSelection {
        throw AggregateCleanupFailure.unused
    }
    func select(
        _ review: NativeReviewedLocalBookSelection, at instant: Date
    ) throws -> NativeLocalBookSelectionAcceptance { throw AggregateCleanupFailure.unused }
    func selectionReceipt(operationID: UUID) -> NativeLocalBookSelectionReceipt? { nil }
    func prepareDeletion(
        source: CalculationReadBasis, replacementSpaceID: SpaceID?
    ) throws -> NativeReviewedLocalBookDeletion { throw AggregateCleanupFailure.unused }
    func delete(
        _ review: NativeReviewedLocalBookDeletion, at instant: Date
    ) throws -> NativeLocalBookDeletionAcceptance { throw AggregateCleanupFailure.unused }
    func prepareCreation(name: String) throws -> NativeReviewedLocalBookCreation {
        throw AggregateCleanupFailure.unused
    }
    func create(
        _ review: NativeReviewedLocalBookCreation, at instant: Date
    ) throws -> NativeLocalBookCreationAcceptance { throw AggregateCleanupFailure.unused }
    func creationReceipt(operationID: UUID) -> NativeLocalBookCreationLookup? { nil }
}

/// Owned book files: the pending list and the retry result are set by each test.
private actor AggregateCleanupFiles: NativeLocalDeletionRecoveryStore {
    private let registry: AggregateCleanupRegistry
    private var pending: [NativeLocalBookDeletionReceipt] = []
    private var cleanup = NativeLocalBookCleanup.complete
    private var substitute: NativeLocalBookDeletionReceipt?
    private(set) var retries: [UUID] = []
    init(registry: AggregateCleanupRegistry) { self.registry = registry }
    func setPending(_ value: [NativeLocalBookDeletionReceipt]) { pending = value }
    func setRetryCleanup(_ value: NativeLocalBookCleanup) { cleanup = value }
    func returnReceipt(_ value: NativeLocalBookDeletionReceipt) { substitute = value }
    func pendingDeletionCleanup() -> [NativeLocalBookDeletionReceipt] { pending }
    func retryDeletionCleanup(
        operationID: UUID, expected: NativeLocalRegistryBasis
    ) async throws -> NativeLocalBookDeletionAcceptance {
        retries.append(operationID)
        let current = await registry.read()
        guard current.basis == expected, let receipt = await registry.deletionReceipt(operationID: operationID) else {
            throw DomainValidationError.conflict
        }
        return .init(receipt: substitute ?? receipt, registry: current, cleanup: cleanup)
    }
}

/// Device-only delivery keys. A concurrent registry write can be injected while keys are retired.
private actor AggregateCleanupKeys: NativeDeferredDeliveryRetiring {
    private let registry: AggregateCleanupRegistry
    private var pending: [UUID] = []
    private var result = NativeDataDeliveryKeyCleanup.complete
    private var changesRegistry = false
    private(set) var retired: [UUID] = []
    init(registry: AggregateCleanupRegistry) { self.registry = registry }
    func setPending(_ value: [UUID]) { pending = value }
    func setResult(_ value: NativeDataDeliveryKeyCleanup) { result = value }
    func changeRegistryWhileWorking() { changesRegistry = true }
    func pendingKeyCleanup() async throws -> [UUID] {
        if changesRegistry { try await registry.advance() }
        return pending
    }
    func retire(operationID: UUID, expected: NativeLocalRegistryBasis) async throws -> NativeDataDeliveryKeyCleanup {
        retired.append(operationID)
        if changesRegistry { try await registry.advance() }
        return result
    }
}
