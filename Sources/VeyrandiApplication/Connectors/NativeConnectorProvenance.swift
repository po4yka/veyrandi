public import Foundation
public import VeyrandiCore

/// Immutable source evidence. No field can activate an adapter or convey a credential.
public struct NativeConnectorEvidence: Codable, Hashable, Sendable {
    public let connectionID: UUID
    public let connectorID: String
    public let manifestRevision: String
    public let recipient: String
    public let region: String
    public let scopes: Set<NativeSourceReadScope>
    public let generation: UInt64
    public let revision: UInt64
    public let phase: NativeConnectorPhase
    public let historicalExpiry: Date?
    public let accounts: [NativeSourceAccount]
    public let bindings: [NativeSourceBinding]

    public init(_ connection: NativeConnectorConnection) {
        connectionID = connection.id; connectorID = connection.manifest.id
        manifestRevision = connection.manifest.revision; recipient = connection.manifest.recipient
        region = connection.region; scopes = connection.selectedScopes
        generation = connection.generation; revision = connection.revision; phase = connection.phase
        historicalExpiry = connection.grant?.expiresAt; accounts = connection.accounts; bindings = connection.bindings
    }
    public init(
        identity: NativeConnectorEvidenceIdentity, state: NativeConnectorEvidenceState,
        read: NativeConnectorEvidenceRead
    ) throws {
        connectionID = identity.connectionID; connectorID = identity.manifest.id
        manifestRevision = identity.manifest.revision; recipient = identity.manifest.recipient
        region = identity.region; scopes = identity.scopes; generation = state.generation
        revision = state.revision; phase = state.phase; historicalExpiry = read.historicalExpiry
        accounts = read.accounts; bindings = read.bindings
        try requireValid()
    }
    private init(original: Self, revision: UInt64) {
        connectionID = original.connectionID; connectorID = original.connectorID
        manifestRevision = original.manifestRevision; recipient = original.recipient; region = original.region
        scopes = original.scopes; generation = original.generation; self.revision = revision; phase = original.phase
        historicalExpiry = original.historicalExpiry; accounts = original.accounts; bindings = original.bindings
    }
    func withRevision(_ revision: UInt64) -> Self { .init(original: self, revision: revision) }

}

public struct NativeConnectorReceiptEvidence: Hashable, Sendable {
    public let operationID: UUID
    public let basis: CalculationReadBasis
    public let expectedRevision: UInt64?
    public let reviewed: NativeConnectorEvidence
    public let accepted: NativeConnectorEvidence
    public init(_ receipt: NativeConnectorReceipt) {
        operationID = receipt.original.operationID; basis = receipt.original.basis
        expectedRevision = receipt.original.expectedRevision
        reviewed = .init(receipt.original.connection); accepted = .init(receipt.connection)
    }
    public init(
        operationID: UUID, basis: CalculationReadBasis, expectedRevision: UInt64?,
        reviewed: NativeConnectorEvidence, accepted: NativeConnectorEvidence
    ) throws {
        try reviewed.requireValid(); try accepted.requireValid()
        guard reviewed.revision < .max, accepted == reviewed.withRevision(reviewed.revision + 1),
            expectedRevision.map({ $0 == reviewed.revision })
                ?? (reviewed.phase == .authorizing && reviewed.revision == 0 && reviewed.generation == 0)
        else { throw DomainValidationError.invalidValue("source evidence revision") }
        self.operationID = operationID; self.basis = basis; self.expectedRevision = expectedRevision
        self.reviewed = reviewed; self.accepted = accepted
    }

}

public struct NativeConnectorProvenance: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let connections: [NativeConnectorEvidence]
    public let receipts: [NativeConnectorReceiptEvidence]
    public init(
        basis: CalculationReadBasis, connections: [NativeConnectorEvidence], receipts: [NativeConnectorReceiptEvidence]
    ) {
        self.basis = basis; self.connections = connections; self.receipts = receipts
    }
}

public protocol NativeConnectorProvenanceReading: Sendable {
    func provenance(expectedBasis: CalculationReadBasis) async throws -> NativeConnectorProvenance
}

public struct NativeConnectorEvidenceIdentity: Sendable {
    public let connectionID: UUID
    public let manifest: NativeConnectorIdentity
    public let region: String
    public let scopes: Set<NativeSourceReadScope>
    public init(
        connectionID: UUID, manifest: NativeConnectorIdentity, region: String, scopes: Set<NativeSourceReadScope>
    ) {
        self.connectionID = connectionID; self.manifest = manifest; self.region = region; self.scopes = scopes
    }
}
public struct NativeConnectorEvidenceState: Sendable {
    public let generation: UInt64
    public let revision: UInt64
    public let phase: NativeConnectorPhase
    public init(generation: UInt64, revision: UInt64, phase: NativeConnectorPhase) {
        self.generation = generation; self.revision = revision; self.phase = phase
    }
}
public struct NativeConnectorEvidenceRead: Sendable {
    public let historicalExpiry: Date?
    public let accounts: [NativeSourceAccount]
    public let bindings: [NativeSourceBinding]
    public init(historicalExpiry: Date?, accounts: [NativeSourceAccount], bindings: [NativeSourceBinding]) {
        self.historicalExpiry = historicalExpiry; self.accounts = accounts; self.bindings = bindings
    }
}
