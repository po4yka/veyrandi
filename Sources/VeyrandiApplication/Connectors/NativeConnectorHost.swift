public import Foundation
public import VeyrandiCore

public actor NativeConnectorHost {
    private let registry: NativeConnectorRegistry
    private let store: any NativeConnectorStore
    private let clock: @Sendable () -> Date
    private var authorizations: [UUID: ConnectorAuthorizationFlight] = [:]
    public init(
        registry: NativeConnectorRegistry, store: any NativeConnectorStore,
        clock: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.registry = registry; self.store = store; self.clock = clock
    }
    public func prepareAuthorization(
        selection: NativeConnectorAuthorizationSelection, source: FinancialEngineRead,
        identity: NativeConnectorOperationIdentity
    ) async throws -> NativeConnectorReceipt {
        let manifest = try registry.adapter(id: selection.connectorID).manifest
        let connection = try NativeConnectorConnection(
            id: identity.connectionID, manifest: manifest, region: selection.region, selectedScopes: selection.scopes,
            attemptID: identity.attemptID, phase: .authorizing)
        return try await store.accept(
            .init(
                operationID: identity.operationID, basis: source.basis, expectedRevision: nil, connection: connection))
    }
    public func finishAuthorization(
        pending: NativeConnectorReceipt, callback: NativeSourceAuthorizationCallback,
        operationID: UUID
    ) async throws -> NativeConnectorReceipt {
        try Task.checkCancellation()
        let request = ConnectorAuthorizationRequest(pending: pending, callback: callback, operationID: operationID)
        let existing =
            authorizations[operationID]
            ?? authorizations.values.first(where: {
                $0.request.pending.connection.id == pending.connection.id
                    || $0.request.pending.connection.attemptID == pending.connection.attemptID
            })
        if let existing {
            guard existing.request == request else { throw DomainValidationError.conflict }
            return try await joinAuthorization(existing)
        }
        // Reserve before any await. The initiating task owns dispatch and its cancellation.
        let flight = ConnectorAuthorizationFlight(request: request, result: ConnectorAuthorizationResult())
        authorizations[operationID] = flight
        do {
            let receipt = try await authorizeOriginal(pending: pending, callback: callback, operationID: operationID)
            await flight.result.resolve(.success(receipt))
            authorizations.removeValue(forKey: operationID)
            return receipt
        } catch {
            await flight.result.resolve(.failure(error))
            authorizations.removeValue(forKey: operationID)
            throw error
        }
    }
    public func bind(
        authorized: NativeConnectorReceipt, choice: NativeConnectorBindingChoice,
        source: FinancialEngineRead, operationID: UUID
    ) async throws -> NativeConnectorReceipt {
        let connection = authorized.connection
        let unit = choice.unit
        let externalAccountID = choice.externalAccountID
        guard try registry.adapter(id: connection.manifest.id).manifest == connection.manifest else {
            throw DomainValidationError.conflict
        }
        guard
            try await store.lookup(operationID: authorized.original.operationID, expectedBasis: source.basis)
                == authorized
        else { throw DomainValidationError.conflict }
        guard Self.sameAuthority(source.basis, historical: authorized.original.basis),
            unit.spaceID == source.basis.spaceID,
            connection.phase == .authorized || connection.phase == .bound,
            let local = source.ledger.units.first(where: { $0.id == unit.id && $0.metadata.state.hasFinancialEffect }),
            connection.accounts.contains(where: {
                $0.id == externalAccountID && $0.currencies.contains(local.currency.code)
            }),
            !connection.bindings.contains(where: { $0.externalAccountID == externalAccountID })
        else { throw DomainValidationError.conflict }
        if let grant = connection.grant { try requireUnexpired(grant) }
        let binding = NativeSourceBinding(
            externalAccountID: externalAccountID, accountID: local.account.id.rawValue,
            unitID: local.id.rawValue, currency: local.currency.code)
        let next = try connection.replacing(
            phase: .bound,
            read: .init(
                grant: connection.grant,
                accounts: connection.accounts, bindings: connection.bindings + [binding]))
        return try await store.accept(
            .init(
                operationID: operationID, basis: source.basis,
                expectedRevision: connection.revision, connection: next))
    }
    public func cancel(
        pending: NativeConnectorReceipt, source: FinancialEngineRead, operationID: UUID
    ) async throws -> NativeConnectorReceipt {
        let connection = pending.connection
        guard Self.sameAuthority(source.basis, historical: pending.original.basis),
            try await store.lookup(operationID: pending.original.operationID, expectedBasis: source.basis) == pending,
            try await store.connections(expectedBasis: source.basis).contains(connection),
            connection.phase == .authorizing, connection.generation < .max
        else {
            throw DomainValidationError.conflict
        }
        return try await store.accept(
            .init(
                operationID: operationID, basis: source.basis, expectedRevision: connection.revision,
                connection: connection.replacing(phase: .cancelled, generation: connection.generation + 1))
        )
    }
    private static func sameAuthority(_ current: CalculationReadBasis, historical: CalculationReadBasis) -> Bool {
        current.spaceID == historical.spaceID && current.storeID == historical.storeID
            && current.principal == historical.principal && current.accessRevision == historical.accessRevision
            && current.storeGeneration >= historical.storeGeneration
    }
    private func requireUnexpired(_ grant: SourceReadGrant) throws {
        let current = clock()
        guard current.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("host clock")
        }
        guard grant.expiresAt > current else { throw DomainValidationError.expired }
    }

}

extension NativeConnectorHost {
    private func authorizeOriginal(
        pending: NativeConnectorReceipt, callback: NativeSourceAuthorizationCallback, operationID: UUID
    ) async throws -> NativeConnectorReceipt {
        let connection = pending.connection
        guard
            try await store.lookup(operationID: pending.original.operationID, expectedBasis: pending.original.basis)
                == pending
        else { throw DomainValidationError.conflict }
        guard connection.phase == .authorizing, connection.attemptID == callback.attemptID,
            connection.manifest.callback == callback.callbackURL,
            try registry.adapter(id: connection.manifest.id).manifest == connection.manifest
        else { throw DomainValidationError.conflict }
        if let prior = try await store.lookup(operationID: operationID, expectedBasis: pending.original.basis) {
            guard prior.original.connection.id == connection.id,
                prior.original.connection.attemptID == connection.attemptID,
                prior.original.connection.generation == connection.generation,
                prior.original.connection.phase == .authorized
            else { throw DomainValidationError.conflict }
            return prior
        }
        let current = try await store.connections(expectedBasis: pending.original.basis)
        guard current.contains(connection) else { throw DomainValidationError.conflict }
        let result = try await registry.adapter(id: connection.manifest.id).authorizeRead(
            request: pending.original, callback: callback)
        try Task.checkCancellation()
        guard try registry.adapter(id: connection.manifest.id).manifest == connection.manifest else {
            throw DomainValidationError.conflict
        }
        guard result.grant.connectionID == connection.id, result.grant.connectorID == connection.manifest.id,
            result.grant.generation == connection.generation,
            result.grant.principalID == pending.original.basis.principal.rawValue,
            result.grant.scopes == connection.selectedScopes
        else { throw DomainValidationError.invalidValue("source read permissions") }
        guard result.permissionInspection == .verifiedReadOnly else {
            throw DomainValidationError.invalidValue("unverified source read permissions")
        }
        try requireUnexpired(result.grant)
        let next = try connection.replacing(
            phase: .authorized, read: .init(grant: result.grant, accounts: result.accounts))
        return try await store.accept(
            .init(
                operationID: operationID, basis: pending.original.basis,
                expectedRevision: connection.revision, connection: next))
    }

    private func joinAuthorization(_ flight: ConnectorAuthorizationFlight) async throws -> NativeConnectorReceipt {
        let request = flight.request, pending = request.pending
        let connection = pending.connection
        guard connection.phase == .authorizing, connection.attemptID == request.callback.attemptID,
            connection.manifest.callback == request.callback.callbackURL,
            try registry.adapter(id: connection.manifest.id).manifest == connection.manifest,
            try await store.lookup(operationID: pending.original.operationID, expectedBasis: pending.original.basis)
                == pending
        else { throw DomainValidationError.conflict }
        // Every joining caller passes the real current authority gate before waiting on the retained promise.
        _ = try await store.connections(expectedBasis: pending.original.basis)
        try Task.checkCancellation()
        let receipt = try await flight.result.value()
        guard try registry.adapter(id: connection.manifest.id).manifest == connection.manifest,
            try await store.lookup(operationID: request.operationID, expectedBasis: pending.original.basis) == receipt
        else { throw DomainValidationError.conflict }
        try Task.checkCancellation()
        return receipt
    }
}

private struct ConnectorAuthorizationRequest: Hashable, Sendable {
    let pending: NativeConnectorReceipt
    let callback: NativeSourceAuthorizationCallback
    let operationID: UUID
}

private struct ConnectorAuthorizationFlight: Sendable {
    let request: ConnectorAuthorizationRequest
    let result: ConnectorAuthorizationResult
}

/// A duplicate retains this promise across its authority await, even after the host removes completed ownership.
private actor ConnectorAuthorizationResult {
    private var outcome: Result<NativeConnectorReceipt, any Error>?
    private var waiters: [UUID: CheckedContinuation<NativeConnectorReceipt, any Error>] = [:]

    func value() async throws -> NativeConnectorReceipt {
        let id = UUID()
        return try await withTaskCancellationHandler {
            try Task.checkCancellation()
            let receipt: NativeConnectorReceipt = try await withCheckedThrowingContinuation { continuation in
                if let outcome { continuation.resume(with: outcome) } else { waiters[id] = continuation }
            }
            try Task.checkCancellation()
            return receipt
        } onCancel: {
            Task { @concurrent in await self.cancelWaiter(id) }
        }
    }

    func resolve(_ outcome: Result<NativeConnectorReceipt, any Error>) {
        self.outcome = outcome
        let pending = waiters.values
        waiters.removeAll()
        for waiter in pending { waiter.resume(with: outcome) }
    }

    private func cancelWaiter(_ id: UUID) {
        waiters.removeValue(forKey: id)?.resume(throwing: CancellationError())
    }
}
