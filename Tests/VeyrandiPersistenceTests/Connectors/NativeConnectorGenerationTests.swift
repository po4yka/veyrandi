import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeConnectorGenerationTests {
    @Test func deliberateLocalCancelAfterFinancialChangePreservesOriginalReceipt() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let host = NativeConnectorHost(
            registry: try .init(adapters: [ConnectorTestAdapter(id: "one")]), store: fixture.store, clock: Date.init)
        let pending = try await fixture.prepare(host: host)
        let current = try await advance(fixture)
        let cancelled = try await host.cancel(pending: pending, source: current, operationID: UUID())
        #expect(cancelled.connection.phase == .cancelled)
        #expect(cancelled.original.basis == current.basis)
        #expect(cancelled.connection.generation == pending.connection.generation + 1)
        #expect(
            try await fixture.store.lookup(operationID: pending.original.operationID, expectedBasis: current.basis)
                == pending)
        #expect(try await fixture.ledger.read(spaceID: fixture.base.space) == current)
    }
    @Test func freshlyReviewedBindingUsesCurrentGenerationWithoutRewritingAuthorization() async throws {
        let fixture = try await ConnectorFixture(); defer { fixture.dispose() }
        let adapter = try ConnectorTestAdapter(id: "one")
        let host = NativeConnectorHost(registry: try .init(adapters: [adapter]), store: fixture.store, clock: Date.init)
        let pending = try await fixture.prepare(host: host)
        let authorized = try await host.finishAuthorization(
            pending: pending,
            callback: .init(attemptID: pending.connection.attemptID, callbackURL: adapter.manifest.callback),
            operationID: UUID())
        let current = try await advance(fixture), operation = UUID()
        let choice = NativeConnectorBindingChoice(
            externalAccountID: "external-one",
            unit: .init(spaceID: fixture.base.space, id: fixture.base.sourceUnit.id))
        await #expect(throws: DomainValidationError.conflict) {
            try await host.bind(authorized: authorized, choice: choice, source: fixture.source, operationID: operation)
        }
        #expect(try await fixture.store.lookup(operationID: operation, expectedBasis: current.basis) == nil)
        let bound = try await host.bind(authorized: authorized, choice: choice, source: current, operationID: operation)
        #expect(bound.original.basis == current.basis)
        #expect(bound.connection.grant == authorized.connection.grant)
        #expect(
            try await fixture.store.lookup(operationID: authorized.original.operationID, expectedBasis: current.basis)
                == authorized)
        #expect(try await fixture.ledger.read(spaceID: fixture.base.space) == current)
    }
    private func advance(_ fixture: ConnectorFixture) async throws -> FinancialEngineRead {
        try await fixture.ledger.commit(
            fixture.base.command(
                "unrelated account",
                [
                    .account(fixture.base.destination), .unit(fixture.base.destinationUnit),
                    .opening(fixture.base.destinationOpening),
                ]), expectedBasis: fixture.source.basis, at: fixture.base.instant
        ).read
    }
}
