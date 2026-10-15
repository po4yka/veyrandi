import VeyrandiCore

extension NativeConnectorConnection {
    public func requireValid() throws {
        let checkedManifest = try NativeConnectorManifest(
            identity: .init(id: manifest.id, revision: manifest.revision, recipient: manifest.recipient),
            capabilities: .init(
                regions: manifest.regions, scopes: manifest.scopes, enabled: manifest.enabled,
                requiresOperatorBackend: manifest.requiresOperatorBackend),
            transport: .init(
                origins: manifest.origins, callback: manifest.callback, authentication: manifest.authentication))
        let checkedGrant = try grant.map {
            try SourceReadGrant(
                identity: .init(
                    connectionID: $0.connectionID, connectorID: $0.connectorID, principalID: $0.principalID,
                    generation: $0.generation), credentialHandle: $0.credentialHandle, scopes: $0.scopes,
                expiresAt: $0.expiresAt)
        }
        let checkedAccounts = try accounts.map {
            try NativeSourceAccount(id: $0.id, name: $0.name, currencies: $0.currencies)
        }
        let checked = try NativeConnectorConnection(
            id: id, manifest: checkedManifest, region: region,
            selectedScopes: selectedScopes, attemptID: attemptID, generation: generation, revision: revision,
            phase: phase, grant: checkedGrant, accounts: checkedAccounts, bindings: bindings)
        guard checked == self else { throw DomainValidationError.invalidValue("connection representation") }
    }
}
