import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

@MainActor
struct NativeDataRestoreSessionTests {
    @Test func prepareRetainsExplicitReviewWithoutFinancialExecution() async throws {
        let fixture = try RestorePresentationFixture()
        let session = fixture.session()
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Reviewed private copy")
        let review = try #require(session.review)
        #expect(review.destinations.first?.book.name == "Reviewed private copy")
        #expect(review.destinations.first?.book.spaceID != fixture.source.book.spaceID)
        #expect(await fixture.store.executions == 0)
        #expect(await fixture.store.retained?.identity.operationID == review.operationID)
        #expect(await session.accept())
        #expect(await fixture.store.executions == 1)
        #expect(session.accepted?.receipt.operationID == review.operationID)
    }
    @Test func aWrongRecoveryCodeIsNamedAndACodeWithSpacesOpensTheBackup() async throws {
        let fixture = try RestorePresentationFixture()
        let session = fixture.session()
        let code = fixture.code.displayText
        await session.prepare(atURL: fixture.url, recoveryText: String(code.dropLast(4)), name: "Copy")
        #expect(session.failed && session.codeFailed)
        #expect(session.review == nil)
        #expect(await fixture.store.retained == nil)
        let grouped = stride(from: 0, to: code.count, by: 4).map { code.dropFirst($0).prefix(4) }
        await session.prepare(atURL: fixture.url, recoveryText: grouped.joined(separator: " "), name: "Copy")
        #expect(session.review != nil && !session.codeFailed)
    }
    @Test func changedRegistryCannotForwardStaleAcceptedSelection() async throws {
        let fixture = try RestorePresentationFixture()
        let callbacks = RestorePresentationCallbacks()
        let session = fixture.session(onAccepted: { callbacks.values.append($0) })
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Reviewed private copy")
        #expect(await session.accept())
        let original = try #require(session.accepted)
        try await fixture.source.registry.advanceRevision()
        await session.openAccepted()
        #expect(callbacks.values.isEmpty)
        #expect(session.accepted == original)
        #expect(session.failed)
    }
    @Test func lockingDuringAwaitedSourceReadWithholdsDecryptionAndReview() async throws {
        let fixture = try RestorePresentationFixture()
        let gate = RestorePresentationGate()
        let session = fixture.session(mayDisclose: { gate.permitted })
        await fixture.source.repository.onNextRead { await MainActor.run { gate.permitted = false } }
        await session.prepare(atURL: fixture.url, recoveryText: fixture.code.displayText, name: "Blocked private copy")
        #expect(session.review == nil && session.intent == nil && session.accepted == nil)
        #expect(await fixture.store.retained == nil)
        #expect(await fixture.store.executions == 0)
        #expect(session.failed)
    }
}

private struct RestorePresentationFixture {
    let source: ExportPresentationFixture
    let store: RestorePresentationStore
    let code: NativeBackupRecoveryCode
    let url = URL(fileURLWithPath: "/SyntheticRestoreBoundary.backup")
    init() throws {
        let source = try ExportPresentationFixture()
        self.source = source
        store = .init(registry: source.registry)
        code = try .init(keyMaterial: Data(repeating: 7, count: 32))
    }
    @MainActor func session(
        mayDisclose: @escaping @MainActor () -> Bool = { true },
        onAccepted: @escaping @MainActor (NativeLocalRegistryRead) async -> Void = { _ in }
    ) -> NativeDataRestoreSession {
        let encoder = ExportControlledEncoder(archive: source.archive)
        let protection = ExportControlledProtection()
        let context = RestorePresentationContext()
        return .init(
            services: .init(
                registry: source.registry, store: store,
                preparation: .init(files: RestorePresentationFile(), encoder: encoder, protection: protection),
                recovery: .init(
                    store: store, encoding: context, archives: encoder, backup: protection,
                    protection: RestorePresentationCipher()),
                source: { id in try await source.repository.read(spaceID: id) }),
            now: Date.init, mayDisclose: mayDisclose, onAccepted: onAccepted)
    }
}
private struct RestorePresentationFile: NativeBackupFileReading {
    func read(atURL url: URL) -> Data { Data("Synthetic UI boundary bytes".utf8) }
}
private struct RestorePresentationContext: NativeLocalRestoreIntentEncoding {
    func encode(_ review: NativeReviewedLocalRestore) -> Data { Data("Controlled review context".utf8) }
    func digest(_ review: NativeReviewedLocalRestore) -> Data { Data(repeating: 9, count: 32) }
    func decode(_ bytes: Data, archive: NativeDataArchive) throws -> NativeReviewedLocalRestore {
        throw ExportPresentationFailure.unavailable
    }
}
private struct RestorePresentationCipher: NativeRestoreIntentProtection {
    func seal(
        _ plaintext: Data, identity: NativeRestoreIntentIdentity, recoveryCode: NativeBackupRecoveryCode
    ) -> Data {
        plaintext
    }
    func open(
        _ ciphertext: Data, identity: NativeRestoreIntentIdentity, recoveryCode: NativeBackupRecoveryCode
    ) -> Data {
        ciphertext
    }
}
private actor RestorePresentationStore: NativeLocalRestoreRecoveryStore {
    private(set) var retained: NativeProtectedLocalRestore?
    private(set) var executions = 0
    private let registry: ExportPresentationRegistry
    init(registry: ExportPresentationRegistry) { self.registry = registry }
    func inspectRestorePreparation(
        _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
    ) -> NativeLocalRestorePreparationLookup { retained.map(NativeLocalRestorePreparationLookup.pending) ?? .absent }
    func retain(_ intent: NativeProtectedLocalRestore, review: NativeReviewedLocalRestore) { retained = intent }
    func pendingRestores() -> [NativeProtectedLocalRestore] { retained.map { [$0] } ?? [] }
    func pendingRestore(operationID: UUID) -> NativeProtectedLocalRestore? { retained }
    func executeRetained(
        _ review: NativeReviewedLocalRestore, intent: NativeProtectedLocalRestore, at instant: Date
    ) async throws -> NativeLocalRestoreAcceptance {
        executions += 1
        let receipt = try NativeLocalRestoreReceipt(
            operationID: review.operationID, canonicalDigest: intent.canonicalDigest, acceptedAt: instant,
            destinations: review.destinations)
        let next = try NativeLocalRegistryRead(
            basis: .init(
                storeID: review.registry.basis.storeID, principal: review.registry.basis.principal,
                revision: review.registry.basis.revision.advanced()),
            books: review.registry.books + review.destinations.map(\.book),
            selectedSpaceID: review.destinations.first?.book.spaceID)
        await registry.publish(next)
        return .init(receipt: receipt, registry: next)
    }
    func abandonRestore(
        _ original: NativeReviewedLocalRestore, expected: NativeLocalRegistryBasis
    ) -> NativeLocalRestoreLookup? { nil }
    func restoreResults() -> [NativeLocalRestoreLookup] { [] }
}

@MainActor private final class RestorePresentationGate { var permitted = true }

@MainActor private final class RestorePresentationCallbacks { var values: [NativeLocalRegistryRead] = [] }
