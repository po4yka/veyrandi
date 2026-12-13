import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorBindingBoundaryTests {
    @Test func unselectedAccountForeignUnitAndExpiredGrantDoNotBind() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let adapter = try ConnectorTestAdapter(id: "one")
        let host = NativeConnectorHost(registry: try .init(adapters: [adapter]), store: fixture.store, clock: Date.init)
        let pending = try await fixture.prepare(host: host)
        let authorized = try await host.finishAuthorization(
            pending: pending,
            callback: .init(attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback),
            operationID: UUID())
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.base.space, id: fixture.base.sourceUnit.id)
        await #expect(throws: (any Error).self) {
            try await host.bind(
                authorized: authorized, choice: .init(externalAccountID: "unselected", unit: unit),
                source: fixture.source, operationID: UUID())
        }
        await #expect(throws: (any Error).self) {
            try await host.bind(
                authorized: authorized,
                choice: .init(
                    externalAccountID: "external-one",
                    unit: .init(spaceID: SpaceID(), id: fixture.base.sourceUnit.id)),
                source: fixture.source, operationID: UUID())
        }
        let expiry = try #require(authorized.connection.grant?.expiresAt)
        let expiredHost = NativeConnectorHost(
            registry: try .init(adapters: [adapter]), store: fixture.store, clock: { expiry })
        await #expect(throws: DomainValidationError.expired) {
            try await expiredHost.bind(
                authorized: authorized, choice: .init(externalAccountID: "external-one", unit: unit),
                source: fixture.source, operationID: UUID())
        }
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis) == [authorized.connection])
    }
    @Test func sourceCurrencyMustMatchExplicitLocalUnit() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let adapter = try CurrencyMismatchTestAdapter()
        let host = NativeConnectorHost(registry: try .init(adapters: [adapter]), store: fixture.store, clock: Date.init)
        let pending = try await fixture.prepare(host: host)
        let authorized = try await host.finishAuthorization(
            pending: pending,
            callback: .init(attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback),
            operationID: UUID())
        await #expect(throws: DomainValidationError.conflict) {
            try await host.bind(
                authorized: authorized,
                choice: .init(
                    externalAccountID: "external-one",
                    unit: .init(spaceID: fixture.base.space, id: fixture.base.sourceUnit.id)),
                source: fixture.source, operationID: UUID())
        }
        #expect(try await fixture.store.connections(expectedBasis: fixture.source.basis) == [authorized.connection])
    }
}
struct CurrencyMismatchTestAdapter: NativeSourceAdapter {
    let manifest: NativeConnectorManifest
    init() throws { manifest = try ConnectorTestAdapter(id: "one").manifest }
    func authorizeRead(
        request: NativeConnectorMutation, callback: NativeSourceAuthorizationCallback
    ) async throws -> NativeSourceAuthorizationResult {
        let valid = try await ConnectorTestAdapter(id: "one").authorizeRead(request: request, callback: callback)
        return try .init(
            grant: valid.grant,
            accounts: [.init(id: "external-one", name: "Synthetic USD account", currencies: ["USD"])],
            permissionInspection: .verifiedReadOnly)
    }
}
