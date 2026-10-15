public import Foundation
import VeyrandiCore

public struct NativeSourceAccount: Codable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let currencies: Set<String>
    public init(id: String, name: String, currencies: Set<String>) throws {
        guard !id.isEmpty, id.count <= 256, !name.isEmpty, name.count <= 256,
            !currencies.isEmpty, currencies.count <= 32
        else { throw DomainValidationError.invalidValue("external account") }
        for currency in currencies { _ = try Currency(code: currency) }
        self.id = id; self.name = name; self.currencies = currencies
    }
}
/// Protected credential handle only. This type has no payment, trade or withdrawal authority.
public struct SourceReadGrant: Codable, Hashable, Sendable {
    public let connectionID: UUID
    public let connectorID: String
    public let principalID: UUID
    public let generation: UInt64
    public let credentialHandle: UUID
    public let scopes: Set<NativeSourceReadScope>
    public let expiresAt: Date
    public init(
        identity: NativeSourceGrantIdentity, credentialHandle: UUID,
        scopes: Set<NativeSourceReadScope>, expiresAt: Date
    ) throws {
        let connectionID = identity.connectionID, connectorID = identity.connectorID
        let principalID = identity.principalID, generation = identity.generation
        guard !connectorID.isEmpty, !scopes.isEmpty, scopes.contains(.accounts),
            expiresAt.timeIntervalSinceReferenceDate.isFinite
        else {
            throw DomainValidationError.invalidValue("source read grant")
        }
        self.connectionID = connectionID; self.connectorID = connectorID; self.principalID = principalID
        self.generation = generation
        self.credentialHandle = credentialHandle; self.scopes = scopes; self.expiresAt = expiresAt
    }
}

public enum NativeSourcePermissionInspection: Hashable, Sendable {
    case verifiedReadOnly, uninspectable, excessive(Set<String>)
}

public struct NativeSourceAuthorizationResult: Sendable {
    public let grant: SourceReadGrant
    public let accounts: [NativeSourceAccount]
    public let permissionInspection: NativeSourcePermissionInspection
    public init(
        grant: SourceReadGrant, accounts: [NativeSourceAccount], permissionInspection: NativeSourcePermissionInspection
    ) {
        self.grant = grant; self.accounts = accounts; self.permissionInspection = permissionInspection
    }
}

public struct NativeSourceAuthorizationCallback: Hashable, Sendable {
    public let attemptID: UUID
    public let callbackURL: URL
    public init(attemptID: UUID, callbackURL: URL) { self.attemptID = attemptID; self.callbackURL = callbackURL }
}

public protocol NativeSourceAdapter: Sendable {
    var manifest: NativeConnectorManifest { get }
    /// The platform/adapter owns its credential setup; the host accepts only read handles and checked accounts.
    func authorizeRead(
        request: NativeConnectorMutation, callback: NativeSourceAuthorizationCallback
    ) async throws -> NativeSourceAuthorizationResult
}

public struct NativeSourceGrantIdentity: Sendable {
    public let connectionID: UUID
    public let connectorID: String
    public let principalID: UUID
    public let generation: UInt64
    public init(connectionID: UUID, connectorID: String, principalID: UUID, generation: UInt64) {
        self.connectionID = connectionID; self.connectorID = connectorID
        self.principalID = principalID; self.generation = generation
    }
}
