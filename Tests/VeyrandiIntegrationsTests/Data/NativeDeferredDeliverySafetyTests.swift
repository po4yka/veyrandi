import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiIntegrations
import VeyrandiPersistence

#if os(macOS)
    extension NativeOperationalProtectionTests {
        @Test func firstRetentionFailureCannotOrphanOperationalKeysFromBookDeletion() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let current = try await fixture.registry.read()
            let original = try NativeDeferredDataDelivery(prepared: fixture.prepared, registry: current.basis)
            let failed = SwiftDataDeferredDeliveryStore(
                rootURL: fixture.actual.root, owner: fixture.owner,
                protection: fixture.crypto,
                commitObserver: { stage in
                    if stage == .beforeSave { throw DeferredDeliveryDiskError.interrupted }
                })
            await #expect(throws: DeferredDeliveryDiskError.interrupted) {
                _ = try await failed.save(original, expectedRevision: nil)
            }
            #expect(try await fixture.store.read(artifactID: original.prepared.id) == nil)
            let source = try #require(fixture.actual.archive.books.first?.source)
            let deleted = try await fixture.registry.delete(
                fixture.registry.prepareDeletion(source: source.basis, replacementSpaceID: nil), at: Date())
            #expect(try await fixture.store.pendingKeyCleanup() == [deleted.receipt.operationID])
            #expect(
                try await fixture.store.retire(
                    operationID: deleted.receipt.operationID, expected: deleted.registry.basis) == .complete)
            #expect(try await operationalKeyExists(fixture.crypto.keys, context: original.context) == false)
        }

        @Test func failedOriginalReservationCannotBeReboundBeforeAnExactRetry() async throws {
            let fixture = try await DeferredDiskFixture.make()
            defer { fixture.dispose() }
            let basis = try await fixture.registry.read().basis
            let original = try NativeDeferredDataDelivery(prepared: fixture.prepared, registry: basis)
            let failed = SwiftDataDeferredDeliveryStore(
                rootURL: fixture.actual.root, owner: fixture.owner,
                protection: fixture.crypto,
                commitObserver: { stage in
                    if stage == .beforeSave { throw DeferredDeliveryDiskError.interrupted }
                })
            await #expect(throws: DeferredDeliveryDiskError.interrupted) {
                _ = try await failed.save(original, expectedRevision: nil)
            }
            let altered = NativePreparedDataDelivery(
                id: original.prepared.id, archive: original.prepared.archive,
                payload: .json(try NativeDataArchiveCodec.encode(original.prepared.archive)))
            await #expect(throws: DomainValidationError.conflict) {
                _ = try await fixture.store.save(.init(prepared: altered, registry: basis), expectedRevision: nil)
            }
            let retained = try await fixture.store.save(original, expectedRevision: nil)
            #expect(retained.prepared == original.prepared)
        }

        @Test func retiredArtifactCannotCreateAKeyFromAnotherStoreActor() async throws {
            let keychain = try DeferredTestKeychain()
            defer { keychain.remove() }
            let service = "dev.po4yka.veyrandi.tests.retired-key.\(UUID().uuidString)"
            let first = try keychain.store(service: service)
            let second = try keychain.store(service: service)
            let registry = NativeLocalRegistryBasis(storeID: UUID(), principal: .init(), revision: .initial)
            let context = try NativeDataOperationalContext(
                artifactID: UUID(), registry: registry,
                revision: .initial, sourceSpaceIDs: [SpaceID()])
            try await first.remove(registryStoreID: registry.storeID, artifactID: context.artifactID)
            await #expect(throws: NativeDataOperationalProtectionError.unavailable) {
                _ = try await CryptoKitDataOperationalProtection(keys: second).seal(
                    Data("Synthetic late creator".utf8), context: context)
            }
            #expect(try await operationalKeyExists(second, context: context) == false)
        }
    }
    private func operationalKeyExists(
        _ store: any NativeDataOperationalKeyStore,
        context: NativeDataOperationalContext
    ) async throws -> Bool {
        do {
            _ = try await store.key(
                registryStoreID: context.registry.storeID, artifactID: context.artifactID, createIfMissing: false)
            return true
        } catch NativeDataOperationalProtectionError.unavailable { return false }
    }
#endif
