import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativePendingRestoreCaptureTests {
    @Test("Complete capture retains actual persisted original protected restore input without execution")
    func capturesActualOriginalPendingInput() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let original = try await Self.pending(fixture)
        let archive = try await fixture.service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        #expect(archive.protectedRestores == [.init(original)])
        #expect(try NativeDataArchiveCodec.decode(NativeDataArchiveCodec.encode(archive)) == archive)
        #expect(try await fixture.registry.pendingRestores() == [original])
        #expect(try await fixture.registry.restoreResults().isEmpty)
        #expect(try await fixture.registry.read() == fixture.registryRead)
    }

    @Test("A backup made while a restore waits holds no bytes of the earlier backup")
    func captureHoldsNoEarlierBackupBytes() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let original = try await Self.pending(fixture)
        let archive = try await fixture.service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        let encoded = String(bytes: try NativeDataArchiveCodec.encode(archive), encoding: .utf8) ?? ""
        #expect(!encoded.contains(original.backupCiphertext.base64EncodedString()))
        #expect(!encoded.contains(original.protectedContext.base64EncodedString()))
        #expect(encoded.contains(original.identity.operationID.uuidString))
        #expect(archive.protectedRestores.first?.backupByteCount == original.backupCiphertext.count)
        #expect(
            archive.protectedRestores.first?.backupChecksum
                == NativeAttachmentContent.checksum(original.backupCiphertext))
    }

    @Test("Private restoration retains protected input only as immutable original source history")
    func restoredInputCannotBecomeAnActivePendingRestore() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let original = try await Self.pending(fixture)
        let archive = try await fixture.service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        #expect(try archive.originalSources().first?.protectedRestores == [.init(original)])
        let source = try #require(archive.books.first?.source)
        let review = try NativeReviewedLocalRestore.prepare(
            archive: archive, registry: fixture.registryRead, authority: .selectedBook(source.basis),
            names: ["Synthetic readonly protected history"])
        _ = try await fixture.registry.restore(review, at: fixture.instant)
        let destination = try #require(review.destinations.first?.book)
        let restored = try fixture.restoredSource(destination)
        let service = NativeDataSnapshotService(
            registry: fixture.registry, source: { _ in restored }, preferences: fixture.preferenceSources,
            restoreIntents: fixture.registry, deliveryHistory: fixture.deliveryHistory)
        let captured = try await service.capture(spaceIDs: [destination.spaceID], at: fixture.instant)
        #expect(captured.protectedRestores.isEmpty)
        #expect(captured.books.first?.importedSources.first?.protectedRestores == [.init(original)])
        #expect(try await fixture.registry.pendingRestores() == [original])
        #expect(try NativeDataArchiveCodec.decode(NativeDataArchiveCodec.encode(captured)) == captured)
    }

    @Test(
        "Changed, unreadable, foreign-owner/store or future protected inputs invalidate actual capture",
        arguments: ["changed", "failed", "foreign-owner", "foreign-store", "future"])
    func rejectsUnstableOrForeignInputs(mode: String) async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let original = try await Self.pending(fixture)
        let basis = fixture.registryRead.basis
        let alteredBasis = NativeLocalRegistryBasis(
            storeID: mode == "foreign-store" ? UUID() : basis.storeID,
            principal: mode == "foreign-owner" ? .init() : basis.principal,
            revision: mode == "future" ? try basis.revision.advanced() : basis.revision)
        let altered = try Self.copy(original, basis: alteredBasis, source: original.sourceSpaceID)
        let boundary = PendingRestoreReadBoundary(
            first: [altered], second: mode == "changed" ? [] : nil, failsClosing: mode == "failed")
        let service = Self.service(fixture, pending: boundary)
        do {
            _ = try await service.capture(spaceIDs: [fixture.space], at: fixture.instant)
            Issue.record("Invalid pending read published an archive")
        } catch {
            #expect(
                mode == "failed"
                    ? error as? PendingRestoreReadFailure == .interrupted
                    : error as? DomainValidationError == .conflict)
        }
        #expect(try await fixture.registry.pendingRestores() == [original])
        #expect(try await fixture.registry.read() == fixture.registryRead)
    }

    @Test("Controlled scope projection retains unbound personal input and excludes unselected source input")
    func projectsSelectedAndUnboundInputsWithoutGrantingAuthority() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let original = try await Self.pending(fixture)
        let unbound = try Self.copy(original, basis: original.registryBasis, source: nil, operationID: UUID())
        let unselected = try Self.copy(original, basis: original.registryBasis, source: SpaceID(), operationID: UUID())
        let boundary = PendingRestoreReadBoundary(first: [unselected, unbound, original], second: nil)
        let captured = try await Self.service(fixture, pending: boundary)
            .capture(spaceIDs: [fixture.space], at: fixture.instant)
        #expect(Set(captured.protectedRestores) == [.init(original), .init(unbound)])
        #expect(try await fixture.registry.pendingRestores() == [original])
    }

    private static func service(
        _ fixture: NativeCaptureFixture, pending: any NativeLocalRestoreRecoveryStore
    ) -> NativeDataSnapshotService {
        let source = NativeDataSnapshotBookSource(
            spaceID: fixture.space, repository: fixture.disk.repository, connectors: fixture.connectors,
            inputs: fixture.inputStores)
        return .init(
            registry: fixture.registry, source: { _ in source }, preferences: fixture.preferenceSources,
            restoreIntents: pending, deliveryHistory: fixture.deliveryHistory)
    }
    private static func copy(
        _ original: NativeProtectedLocalRestore, basis: NativeLocalRegistryBasis, source: SpaceID?,
        operationID: UUID? = nil
    ) throws -> NativeProtectedLocalRestore {
        try .init(
            identity: .init(
                operationID: operationID ?? original.identity.operationID,
                sourceArtifactID: original.identity.sourceArtifactID),
            registryBasis: basis, sourceSpaceID: source, canonicalDigest: original.canonicalDigest,
            backupCiphertext: original.backupCiphertext, protectedContext: original.protectedContext)
    }

    static func pending(_ fixture: NativeCaptureFixture) async throws -> NativeProtectedLocalRestore {
        let archive = try await fixture.service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        let source = try #require(archive.books.first?.source)
        let review = try NativeReviewedLocalRestore.prepare(
            archive: archive, registry: fixture.registryRead, authority: .selectedBook(source.basis),
            names: ["Synthetic pending private copy"])
        // Opaque storage/capture boundary only. Real authenticated cipher proof is in Integration tests.
        let intent = try NativeProtectedLocalRestore(
            identity: .init(operationID: review.operationID, sourceArtifactID: UUID()),
            registryBasis: fixture.registryRead.basis, sourceSpaceID: fixture.space,
            canonicalDigest: NativeLocalRestoreIntentCodec().digest(review),
            backupCiphertext: Data("Controlled opaque original backup bytes".utf8),
            protectedContext: Data("Controlled opaque original protected context".utf8))
        try await fixture.registry.retain(intent, review: review)
        return intent
    }
}
