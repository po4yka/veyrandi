import Foundation
import Testing
import VeyrandiApplication
@testable import VeyrandiPersistence

struct NativeConnectorDataCaptureTests {
    @Test func completeCaptureRetainsRealConnectionReceiptsWithoutCredentials() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let store = try SwiftDataConnectorStore(
            storeURL: fixture.disk.directory.appending(path: "connections.sqlite"),
            ledger: fixture.disk.repository, spaceID: fixture.space, options: .init(clock: Date.init))
        let adapter = try ConnectorTestAdapter(id: "one")
        let host = NativeConnectorHost(registry: try .init(adapters: [adapter]), store: store, clock: Date.init)
        let pending = try await host.prepareAuthorization(
            selection: .init(connectorID: "one", region: "GE", scopes: [.accounts, .balances]), source: source,
            identity: .init(operationID: UUID(), connectionID: UUID(), attemptID: UUID()))
        let authorized = try await host.finishAuthorization(
            pending: pending,
            callback: .init(attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback),
            operationID: UUID())
        let archive = try await fixture.service.capture(spaceIDs: [fixture.space], at: fixture.instant)
        let bytes = try NativeDataArchiveCodec.encode(archive)
        let text = try #require(String(data: bytes, encoding: .utf8))
        #expect(text.contains(pending.connection.id.uuidString))
        #expect(text.contains(pending.original.operationID.uuidString))
        #expect(text.contains(authorized.original.operationID.uuidString))
        #expect(!text.contains(try #require(authorized.connection.grant?.credentialHandle.uuidString)))
        #expect(!text.contains("credentialHandle"))
        let wire = try JSONDecoder().decode(NativeDataWireArchive.self, from: bytes)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        let reencoded = try encoder.encode(wire)
        #expect(reencoded == bytes)
        #expect(try NativeDataArchiveCodec.decode(bytes) == archive)
        #expect(try await fixture.disk.repository.read(spaceID: fixture.space) == source)
    }
}
