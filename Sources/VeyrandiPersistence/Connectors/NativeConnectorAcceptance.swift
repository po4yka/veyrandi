import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeConnectorAcceptance {
    static func validate(
        _ mutation: NativeConnectorMutation, connections: [NativeConnectorConnection], source: FinancialEngineRead,
        at instant: Date
    ) throws {
        let next = mutation.connection
        try next.requireValid()
        guard instant.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("connection time")
        }
        let prior = connections.first { $0.id == next.id }
        if let prior {
            guard mutation.expectedRevision == prior.revision, next.revision == prior.revision,
                next.manifest == prior.manifest, next.region == prior.region,
                next.selectedScopes == prior.selectedScopes,
                next.attemptID == prior.attemptID
            else { throw DomainValidationError.conflict }
            try continuation(next, prior: prior)
        } else {
            guard mutation.expectedRevision == nil, next.phase == .authorizing, next.revision == 0, next.generation == 0
            else {
                throw DomainValidationError.conflict
            }
        }
        if let grant = next.grant {
            guard grant.connectionID == next.id, grant.connectorID == next.manifest.id,
                grant.generation == next.generation, grant.principalID == source.basis.principal.rawValue
            else {
                throw DomainValidationError.scopeMismatch
            }
            guard grant.expiresAt > instant else { throw DomainValidationError.expired }
        }
        for binding in next.bindings {
            guard let unit = source.ledger.units.first(where: { $0.id.rawValue == binding.unitID }),
                unit.metadata.state.hasFinancialEffect, unit.currency.code == binding.currency,
                unit.account.id.rawValue == binding.accountID,
                source.ledger.accounts.contains(where: {
                    $0.id == unit.account.id && $0.metadata.state.hasFinancialEffect
                })
            else { throw DomainValidationError.scopeMismatch }
        }

    }
    private static func continuation(_ next: NativeConnectorConnection, prior: NativeConnectorConnection) throws {
        switch (prior.phase, next.phase) {
        case (.authorizing, .authorized):
            guard next.generation == prior.generation else { throw DomainValidationError.conflict }
        case (.authorizing, .cancelled):
            guard prior.generation < .max, next.generation == prior.generation + 1 else {
                throw DomainValidationError.conflict
            }
        case (.authorized, .bound), (.bound, .bound):
            guard next.generation == prior.generation, next.grant == prior.grant, next.accounts == prior.accounts,
                next.bindings.count == prior.bindings.count + 1, next.bindings.starts(with: prior.bindings)
            else { throw DomainValidationError.conflict }
        default: throw DomainValidationError.conflict
        }
    }
}
