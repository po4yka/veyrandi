import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorContractTests {
    @Test func reviewedAuthorizationAndBindingReopenWithoutFinancialEffect() async throws {
        let fixture = try await ConnectorFixture()
        defer { fixture.dispose() }
        let registry = try NativeConnectorRegistry(adapters: [
            ConnectorTestAdapter(id: "one"), ConnectorTestAdapter(id: "two"),
        ])
        #expect(registry.discovery(region: "GE", scopes: [.accounts, .balances]).map(\.id) == ["one", "two"])
        #expect(try NativeConnectorRegistry().discovery(region: "GE", scopes: [.accounts]).isEmpty)
        let host = NativeConnectorHost(registry: registry, store: fixture.store, clock: Date.init)
        let pending = try await host.prepareAuthorization(
            selection: .init(connectorID: "one", region: "GE", scopes: [.accounts, .balances]), source: fixture.source,
            identity: .init(operationID: UUID(), connectionID: UUID(), attemptID: UUID()))
        #expect(pending.connection.phase == .authorizing)
        let authorized = try await host.finishAuthorization(
            pending: pending,
            callback: .init(attemptID: pending.connection.attemptID, callbackURL: pending.connection.manifest.callback),
            operationID: UUID())
        let bound = try await host.bind(
            authorized: authorized,
            choice: .init(
                externalAccountID: "external-one",
                unit: .init(spaceID: fixture.base.space, id: fixture.base.sourceUnit.id)),
            source: fixture.source, operationID: UUID())
        #expect(bound.connection.phase == .bound)
        #expect(bound.connection.bindings.first?.unitID == fixture.base.sourceUnit.id.rawValue)
        let reopened = try fixture.reopen()
        #expect(try await reopened.connections(expectedBasis: fixture.source.basis) == [bound.connection])
        #expect(
            try await reopened.lookup(operationID: bound.original.operationID, expectedBasis: fixture.source.basis)
                == bound)
        #expect(try await fixture.ledger.read(spaceID: fixture.base.space) == fixture.source)
    }
}

struct ConnectorTestAdapter: NativeSourceAdapter {
    let manifest: NativeConnectorManifest
    init(id: String, permissions: Set<String> = []) throws {
        manifest = try .init(
            identity: .init(id: id, revision: "1", recipient: "Synthetic contract recipient"),
            capabilities: .init(regions: ["GE"], scopes: [.accounts, .balances]),
            transport: .init(
                origins: [try #require(URL(string: "https://example.test"))],
                callback: try #require(URL(string: "https://example.test/callback")), authentication: .oauth))
        self.permissions = permissions
    }
    let permissions: Set<String>
    func authorizeRead(
        request: NativeConnectorMutation, callback: NativeSourceAuthorizationCallback
    ) async throws -> NativeSourceAuthorizationResult {
        try .init(
            grant: .init(
                identity: .init(
                    connectionID: request.connection.id, connectorID: manifest.id,
                    principalID: request.basis.principal.rawValue, generation: request.connection.generation),
                credentialHandle: UUID(), scopes: request.connection.selectedScopes,
                expiresAt: Date(timeIntervalSince1970: 9_000_000_000)),
            accounts: [.init(id: "external-one", name: "Synthetic external account", currencies: ["EUR"])],
            permissionInspection: permissions.isEmpty ? .verifiedReadOnly : .excessive(permissions))
    }
}

struct ConnectorFixture {
    let base: NativeLedgerFixture
    let folder: URL
    let ledger: SwiftDataLedgerRepository
    let source: FinancialEngineRead
    let store: SwiftDataConnectorStore
    var storeURL: URL { folder.appending(path: "connections.sqlite") }
    init() async throws {
        base = try NativeLedgerFixture()
        folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        ledger = try .init(
            storeURL: folder.appending(path: "ledger.sqlite"), spaceID: base.space, localOwner: base.owner,
            clock: Date.init)
        let initial = try await ledger.read(spaceID: base.space)
        source = try await ledger.commit(
            base.command("setup", [.account(base.source), .unit(base.sourceUnit), .opening(base.sourceOpening)]),
            expectedBasis: initial.basis, at: base.instant
        ).read
        store = try .init(
            storeURL: folder.appending(path: "connections.sqlite"), ledger: ledger, spaceID: base.space,
            options: .init(clock: Date.init))
    }
    func reopen(
        storageAllowsSave: Bool = true, observer: (@Sendable (LedgerCommitStage) throws -> Void)? = nil,
        clock: @escaping @Sendable () -> Date = { Date() }
    ) throws -> SwiftDataConnectorStore {
        try .init(
            storeURL: storeURL, ledger: ledger, spaceID: base.space,
            options: .init(
                storageAllowsSave: storageAllowsSave,
                observer: observer, clock: clock))
    }
    func dispose() { try? FileManager.default.removeItem(at: folder) }
}
