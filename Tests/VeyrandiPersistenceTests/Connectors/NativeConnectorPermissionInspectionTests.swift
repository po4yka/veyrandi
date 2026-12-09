import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorPermissionInspectionTests {
    @Test func uninspectableCredentialCannotSilentlyBecomeVerifiedReadAuthority() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let adapter = try UninspectableTestAdapter()
        let host = NativeConnectorHost(registry: try .init(adapters: [adapter]), store: fixture.store, clock: Date.init)
        let pending = try await fixture.prepare(host: host)
        await #expect(throws: (any Error).self) {
            try await host.finishAuthorization(
                pending: pending,
                callback: .init(attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback),
                operationID: UUID())
        }
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis) == [pending.connection])
    }
}
struct UninspectableTestAdapter: NativeSourceAdapter {
    let manifest: NativeConnectorManifest
    init() throws { manifest = try ConnectorTestAdapter(id: "one").manifest }
    func authorizeRead(
        request: NativeConnectorMutation, callback: NativeSourceAuthorizationCallback
    ) async throws -> NativeSourceAuthorizationResult {
        let valid = try await ConnectorTestAdapter(id: "one").authorizeRead(request: request, callback: callback)
        return .init(grant: valid.grant, accounts: valid.accounts, permissionInspection: .uninspectable)
    }
}
