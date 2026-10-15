public import Foundation
public import VeyrandiCore

public enum NativeConnectorPhase: String, Codable, Hashable, Sendable { case authorizing, authorized, bound, cancelled }
public struct NativeSourceBinding: Codable, Hashable, Sendable {
    public let externalAccountID: String
    public let accountID: UUID
    public let unitID: UUID
    public let currency: String
    public init(externalAccountID: String, accountID: UUID, unitID: UUID, currency: String) {
        self.externalAccountID = externalAccountID; self.accountID = accountID; self.unitID = unitID
        self.currency = currency
    }
}
public struct NativeConnectorConnection: Codable, Hashable, Sendable {
    public let id: UUID
    public let manifest: NativeConnectorManifest
    public let region: String
    public let selectedScopes: Set<NativeSourceReadScope>
    public let attemptID: UUID
    public let generation: UInt64
    public let revision: UInt64
    public let phase: NativeConnectorPhase
    public let grant: SourceReadGrant?
    public let accounts: [NativeSourceAccount]
    public let bindings: [NativeSourceBinding]

    public init(
        id: UUID, manifest: NativeConnectorManifest, region: String, selectedScopes: Set<NativeSourceReadScope>,
        attemptID: UUID, generation: UInt64 = 0, revision: UInt64 = 0, phase: NativeConnectorPhase,
        grant: SourceReadGrant? = nil, accounts: [NativeSourceAccount] = [], bindings: [NativeSourceBinding] = []
    ) throws {
        guard manifest.supports(region: region, scopes: selectedScopes), accounts.count <= 1024,
            Set(accounts.map(\.id)).count == accounts.count,
            Set(bindings.map(\.externalAccountID)).count == bindings.count,
            bindings.allSatisfy({ binding in
                accounts.contains { $0.id == binding.externalAccountID && $0.currencies.contains(binding.currency) }
            }), grant.map({ $0.scopes == selectedScopes }) ?? true
        else { throw DomainValidationError.invalidValue("connection scope") }
        switch phase {
        case .authorizing, .cancelled:
            guard grant == nil, accounts.isEmpty, bindings.isEmpty else { throw DomainValidationError.conflict }
        case .authorized, .bound:
            guard grant != nil, !accounts.isEmpty, (phase == .bound) == !bindings.isEmpty else {
                throw DomainValidationError.conflict
            }
        }
        self.id = id; self.manifest = manifest; self.region = region.uppercased(); self.selectedScopes = selectedScopes
        self.attemptID = attemptID; self.generation = generation; self.revision = revision; self.phase = phase
        self.grant = grant; self.accounts = accounts; self.bindings = bindings
    }
    public func replacing(
        phase: NativeConnectorPhase, revision: UInt64? = nil, generation: UInt64? = nil,
        read: NativeConnectorReadAccess = .init()
    ) throws -> Self {
        try .init(
            id: id, manifest: manifest, region: region, selectedScopes: selectedScopes, attemptID: attemptID,
            generation: generation ?? self.generation, revision: revision ?? self.revision,
            phase: phase, grant: read.grant, accounts: read.accounts, bindings: read.bindings)
    }
}
public struct NativeConnectorMutation: Hashable, Sendable {
    public let operationID: UUID
    public let basis: CalculationReadBasis
    public let expectedRevision: UInt64?
    public let connection: NativeConnectorConnection
    public init(
        operationID: UUID, basis: CalculationReadBasis, expectedRevision: UInt64?, connection: NativeConnectorConnection
    ) {
        self.operationID = operationID; self.basis = basis; self.expectedRevision = expectedRevision
        self.connection = connection
    }
}
public struct NativeConnectorReceipt: Hashable, Sendable {
    public let original: NativeConnectorMutation
    public let connection: NativeConnectorConnection
    public init(original: NativeConnectorMutation, connection: NativeConnectorConnection) {
        self.original = original; self.connection = connection
    }
}
public protocol NativeConnectorStore: NativeConnectorProvenanceReading {
    func connections(expectedBasis: CalculationReadBasis) async throws -> [NativeConnectorConnection]
    func receipts(expectedBasis: CalculationReadBasis) async throws -> [NativeConnectorReceipt]
    func lookup(operationID: UUID, expectedBasis: CalculationReadBasis) async throws -> NativeConnectorReceipt?
    func accept(_ mutation: NativeConnectorMutation) async throws -> NativeConnectorReceipt
}
