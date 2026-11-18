import Foundation
public import VeyrandiCore

public extension NativeConnectorEvidence {
    func requireValid() throws {
        guard !connectorID.isEmpty, connectorID.count <= 128,
            connectorID.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }),
            !manifestRevision.isEmpty, manifestRevision.count <= 128, !recipient.isEmpty, recipient.count <= 256,
            region == region.uppercased(), scopes.contains(.accounts), accounts.count <= 1024,
            Set(accounts.map(\.id)).count == accounts.count,
            Set(bindings.map(\.externalAccountID)).count == bindings.count,
            historicalExpiry.map({ $0.timeIntervalSinceReferenceDate.isFinite }) ?? true
        else { throw DomainValidationError.invalidValue("source evidence") }
        _ = try SourceEligibility(regionCodes: [region], availability: .supported)
        for account in accounts {
            _ = try NativeSourceAccount(id: account.id, name: account.name, currencies: account.currencies)
        }
        for binding in bindings {
            guard
                accounts.contains(where: {
                    $0.id == binding.externalAccountID && $0.currencies.contains(binding.currency)
                })
            else { throw DomainValidationError.invalidValue("source evidence binding") }
        }
        switch phase {
        case .authorizing, .cancelled:
            guard historicalExpiry == nil, accounts.isEmpty, bindings.isEmpty else {
                throw DomainValidationError.conflict
            }
        case .authorized, .bound:
            guard historicalExpiry != nil, !accounts.isEmpty, (phase == .bound) == !bindings.isEmpty
            else { throw DomainValidationError.conflict }
        }
    }
}

public extension NativeConnectorProvenance {
    /// Validate only original read-only facts against their captured source. This grants no restored access.
    func requireValid(source: FinancialEngineRead) throws {
        guard basis == source.basis, connections.count <= 1024, receipts.count <= 4096,
            Set(connections.map(\.connectionID)).count == connections.count,
            Set(receipts.map(\.operationID)).count == receipts.count
        else { throw DomainValidationError.scopeMismatch }
        var latest: [UUID: NativeConnectorEvidence] = [:]
        for receipt in receipts {
            _ = try NativeConnectorReceiptEvidence(
                operationID: receipt.operationID, basis: receipt.basis,
                expectedRevision: receipt.expectedRevision, reviewed: receipt.reviewed, accepted: receipt.accepted)
            try requireOriginalAuthority(receipt.basis)
            try requireContinuation(receipt, prior: latest[receipt.reviewed.connectionID])
            try requireBindings(receipt.accepted, source: source)
            latest[receipt.accepted.connectionID] = receipt.accepted
        }
        guard latest.count == connections.count, connections.allSatisfy({ latest[$0.connectionID] == $0 })
        else { throw DomainValidationError.invalidValue("source evidence history") }
    }
    /// A receipt is an earlier or equal read of the same store. A sync rebuild raises the access generation and
    /// can repeat a store generation, so the store generation orders reads only inside one access generation.
    private func requireOriginalAuthority(_ original: CalculationReadBasis) throws {
        guard original.spaceID == basis.spaceID, original.storeID == basis.storeID,
            original.principal == basis.principal, original.accessRevision.spaceID == basis.accessRevision.spaceID,
            original.accessRevision.generation < basis.accessRevision.generation
                || (original.accessRevision.generation == basis.accessRevision.generation
                    && original.storeGeneration <= basis.storeGeneration)
        else { throw DomainValidationError.scopeMismatch }
    }
    private func requireBindings(_ evidence: NativeConnectorEvidence, source: FinancialEngineRead) throws {
        for binding in evidence.bindings {
            guard let unit = source.ledger.units.first(where: { $0.id.rawValue == binding.unitID }),
                unit.account.id.rawValue == binding.accountID, unit.currency.code == binding.currency
            else { throw DomainValidationError.scopeMismatch }
        }
    }
    private func requireContinuation(
        _ receipt: NativeConnectorReceiptEvidence, prior: NativeConnectorEvidence?
    ) throws {
        let next = receipt.reviewed
        // The store keeps the newest receipts only, so the first receipt of a connection in this evidence either
        // starts the connection or continues receipts that left the store. Its own construction checked both forms.
        guard let prior else { return }
        guard receipt.expectedRevision == prior.revision, next.revision == prior.revision,
            next.connectorID == prior.connectorID, next.manifestRevision == prior.manifestRevision,
            next.recipient == prior.recipient, next.region == prior.region, next.scopes == prior.scopes
        else { throw DomainValidationError.conflict }
        switch (prior.phase, next.phase) {
        case (.authorizing, .authorized):
            guard next.generation == prior.generation else { throw DomainValidationError.conflict }
        case (.authorizing, .cancelled):
            guard prior.generation < .max, next.generation == prior.generation + 1 else {
                throw DomainValidationError.conflict
            }
        case (.authorized, .bound), (.bound, .bound):
            guard next.generation == prior.generation, next.historicalExpiry == prior.historicalExpiry,
                next.accounts == prior.accounts, next.bindings.count == prior.bindings.count + 1,
                next.bindings.starts(with: prior.bindings)
            else { throw DomainValidationError.conflict }
        default: throw DomainValidationError.conflict
        }
    }
}
