import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeDeliveryAfterRebuildTests {
    @Test("A sync rebuild keeps earlier export records readable, so a later capture can read its history")
    func rebuildKeepsRetainedDeliveriesReadable() async throws {
        let fixture = try await NativeCaptureFixture.make()
        let otherFolder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: otherFolder, withIntermediateDirectories: true)
        defer {
            fixture.dispose()
            try? FileManager.default.removeItem(at: otherFolder)
        }
        let space = fixture.space, registry = fixture.registryRead
        let owner = try LocalIdentity(id: registry.basis.principal, displayName: "Synthetic capture owner")
        let store = SwiftDataDeferredDeliveryStore(
            rootURL: fixture.disk.directory, owner: owner, protection: PlainDeliveryProtection())
        let archive = try await fixture.service.capture(spaceIDs: [space], at: fixture.instant, format: .json)
        let prepared = NativePreparedDataDelivery(
            id: UUID(), archive: archive, payload: .json(try NativeDataArchiveCodec.encode(archive)))
        _ = try await store.save(try .init(prepared: prepared, registry: registry.basis), expectedRevision: nil)
        #expect(try await history(store, space, registry) == [prepared.id])

        // Another device saved an earlier command, so this device rebuilds its book and raises its access generation.
        let before = try await fixture.disk.repository.read(spaceID: space)
        let earlierInstant = Date(timeIntervalSince1970: 1_000_000)
        let other = try SwiftDataLedgerRepository(
            storeURL: otherFolder.appending(path: "ledger.sqlite"), spaceID: space, localOwner: owner)
        let earlier = try Account(
            metadata: RecordMetadata(spaceID: space, createdAt: earlierInstant), name: "Earlier", type: .cash)
        _ = try await other.commit(
            LedgerCommand(
                identity: CommandIdentity(payloadDigest: "earlier"), operations: [.account(earlier)],
                authorDeviceID: UUID(), detailedHistory: false),
            expectedBasis: other.read(spaceID: space).basis, at: earlierInstant)
        let merge = try await fixture.disk.repository.merge(
            other.syncCommands(spaceID: space).map(\.command), held: [], spaceID: space)
        #expect(merge.replayed)
        let rebuilt = try await fixture.disk.repository.read(spaceID: space)
        #expect(rebuilt.basis.accessRevision != before.basis.accessRevision)

        #expect(try await history(store, space, registry) == [prepared.id])
        #expect(try await store.pending().map(\.prepared.id) == [prepared.id])
    }
}

private func history(
    _ store: SwiftDataDeferredDeliveryStore, _ space: SpaceID, _ registry: NativeLocalRegistryRead
) async throws -> [UUID] {
    try await store.history(spaceIDs: [space], registry: registry).map(\.identity.artifactID)
}

/// Stores the payload as it is. These tests do not claim ciphertext or Keychain behavior.
private struct PlainDeliveryProtection: NativeDataOperationalProtection {
    func seal(_ plaintext: Data, context: NativeDataOperationalContext) async throws -> Data { plaintext }
    func open(_ ciphertext: Data, context: NativeDataOperationalContext) async throws -> Data { ciphertext }
    func removeKey(context: NativeDataOperationalContext) async throws {}
}
