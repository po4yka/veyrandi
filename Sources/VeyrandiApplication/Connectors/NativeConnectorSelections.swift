public import Foundation
public import VeyrandiCore

public struct NativeConnectorAuthorizationSelection: Sendable {
    public let connectorID: String
    public let region: String
    public let scopes: Set<NativeSourceReadScope>
    public init(connectorID: String, region: String, scopes: Set<NativeSourceReadScope>) {
        self.connectorID = connectorID; self.region = region; self.scopes = scopes
    }
}
public struct NativeConnectorOperationIdentity: Sendable {
    public let operationID: UUID
    public let connectionID: UUID
    public let attemptID: UUID
    public init(operationID: UUID, connectionID: UUID, attemptID: UUID) {
        self.operationID = operationID; self.connectionID = connectionID; self.attemptID = attemptID
    }
}
public struct NativeConnectorBindingChoice: Sendable {
    public let externalAccountID: String
    public let unit: ScopedReference<AccountUnit>
    public init(externalAccountID: String, unit: ScopedReference<AccountUnit>) {
        self.externalAccountID = externalAccountID; self.unit = unit
    }
}
public struct NativeConnectorReadAccess: Sendable {
    public let grant: SourceReadGrant?
    public let accounts: [NativeSourceAccount]
    public let bindings: [NativeSourceBinding]
    public init(
        grant: SourceReadGrant? = nil, accounts: [NativeSourceAccount] = [], bindings: [NativeSourceBinding] = []
    ) {
        self.grant = grant; self.accounts = accounts; self.bindings = bindings
    }
}
