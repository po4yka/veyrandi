public import Foundation
public import VeyrandiCore

public struct NativeDataConnectorBinding: Hashable, Sendable {
    public let connectionID: UUID
    public let externalAccountID: String
    public let source: ScopedReference<AccountUnit>
    public let destination: ScopedReference<AccountUnit>
    public let currency: Currency
    public init(
        connectionID: UUID, externalAccountID: String, source: ScopedReference<AccountUnit>,
        destination: ScopedReference<AccountUnit>, currency: Currency
    ) {
        self.connectionID = connectionID; self.externalAccountID = externalAccountID
        self.source = source; self.destination = destination; self.currency = currency
    }
}

public struct NativeDataOriginalSourceContext: Sendable {
    public let archiveID: UUID
    public let capturedAt: Date
    public let connectorBindings: [NativeDataConnectorBinding]
    public let eventBindings: [UUID: UUID]
    public init(
        archiveID: UUID, capturedAt: Date, connectorBindings: [NativeDataConnectorBinding],
        eventBindings: [UUID: UUID] = [:]
    ) {
        self.eventBindings = eventBindings
        self.archiveID = archiveID; self.capturedAt = capturedAt; self.connectorBindings = connectorBindings
    }
}

public extension NativeDataOriginalSource {
    func requireConnectorDestinations(in read: FinancialEngineRead) throws {
        let expected = connectors.connections.flatMap { connection in
            connection.bindings.map { (connection.connectionID, $0) }
        }
        guard connectorBindings.count == expected.count,
            Set(connectorBindings.map { $0.connectionID.uuidString + ":" + $0.externalAccountID }).count
                == expected.count
        else { throw DomainValidationError.invalidValue("restored connection bindings") }
        for mapping in connectorBindings {
            guard
                let pair = expected.first(where: {
                    $0.0 == mapping.connectionID && $0.1.externalAccountID == mapping.externalAccountID
                }), mapping.source.spaceID == source.basis.spaceID, mapping.source.id.rawValue == pair.1.unitID,
                mapping.currency.code == pair.1.currency,
                mapping.destination.spaceID == read.basis.spaceID,
                let unit = read.ledger.units.first(where: { $0.id == mapping.destination.id }),
                unit.currency == mapping.currency
            else { throw DomainValidationError.scopeMismatch }
            let correspondence = Set(
                read.ledger.execution.importedReceipts.flatMap(\.targetBindings)
                    .filter { $0.source == .unit(mapping.source) }.map(\.destination))
            guard correspondence == [.unit(mapping.destination)] else {
                throw DomainValidationError.scopeMismatch
            }
        }
    }
    func remappingConnectorDestinations(using restored: LedgerRestoredBook) throws -> NativeDataOriginalSource {
        let mappings = try connectorBindings.map { mapping in
            NativeDataConnectorBinding(
                connectionID: mapping.connectionID, externalAccountID: mapping.externalAccountID,
                source: mapping.source, destination: try restored.reference(for: mapping.destination),
                currency: mapping.currency)
        }
        let targets = Dictionary(
            uniqueKeysWithValues: restored.identityBindings.compactMap { identity, target in
                identity.isTarget(LedgerEvent.self) ? (identity.rawValue, target.rawValue) : nil
            })
        let events = try eventBindings.mapValues { id in
            guard let destination = targets[id] else { throw DomainValidationError.missingReference("restored event") }
            return destination
        }
        return try .init(
            context: .init(
                archiveID: archiveID, capturedAt: capturedAt, connectorBindings: mappings, eventBindings: events),
            book: .init(source: source, connectors: connectors, inputs: inputs), preferences: preferences,
            evidence: .init(protectedRestores: protectedRestores, deliveryHistory: deliveryHistory))
    }
}
