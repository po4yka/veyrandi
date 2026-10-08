public enum CrossSpaceTransferState: Hashable, Sendable { case pending, complete, conflict(String) }

public struct TransferSide: Hashable, Sendable {
    public let event: ScopedReference<LedgerEvent>
    public let command: ScopedReference<CommandResult>
    public let amount: Money
    public let accessRevision: Revision
    public let acknowledged: Bool
    public init(
        event: ScopedReference<LedgerEvent>, command: ScopedReference<CommandResult>,
        amount: Money, accessRevision: Revision, acknowledged: Bool = false
    ) throws {
        try command.require(spaceID: event.spaceID)
        try amount.requireNonzero()
        try amount.requireEntryPrecision()
        self.event = event
        self.command = command
        self.amount = amount
        self.accessRevision = accessRevision
        self.acknowledged = acknowledged
    }
}

public struct CrossSpaceDisclosure: Hashable, Sendable {
    public let permittedReaderSpaces: Set<SpaceID>
    public let counterpartLabel: String?
    public init(permittedReaderSpaces: Set<SpaceID>, counterpartLabel: String? = nil) {
        self.permittedReaderSpaces = permittedReaderSpaces
        self.counterpartLabel = counterpartLabel
    }
}

public struct CrossSpaceTransferTerms: Hashable, Sendable {
    public let disclosure: CrossSpaceDisclosure
    public let state: CrossSpaceTransferState
    public let conversionBasis: ExchangeRateBasis?
    public init(
        disclosure: CrossSpaceDisclosure, state: CrossSpaceTransferState = .pending,
        conversionBasis: ExchangeRateBasis? = nil
    ) {
        self.disclosure = disclosure
        self.state = state
        self.conversionBasis = conversionBasis
    }
}

public struct CrossSpaceTransfer: Hashable, DomainEntity {
    public static let stableTag = "CrossSpaceTransfer"
    public let id: EntityID<CrossSpaceTransfer>
    public let source: TransferSide
    public let destination: TransferSide
    public let terms: CrossSpaceTransferTerms
    public var disclosure: CrossSpaceDisclosure { terms.disclosure }
    public var state: CrossSpaceTransferState { terms.state }
    public init(
        id: EntityID<CrossSpaceTransfer> = .init(), source: TransferSide, destination: TransferSide,
        terms: CrossSpaceTransferTerms
    ) throws {
        guard source.event.spaceID != destination.event.spaceID else {
            throw DomainValidationError.invalidValue("bilateral spaces")
        }
        guard source.amount.isNegative, destination.amount.isPositive else {
            throw DomainValidationError.invalidValue("bilateral transfer direction")
        }
        try Self.validateAmounts(source: source, destination: destination, basis: terms.conversionBasis)
        guard terms.disclosure.permittedReaderSpaces.isSubset(of: [source.event.spaceID, destination.event.spaceID])
        else {
            throw DomainValidationError.scopeMismatch
        }
        try Self.validateState(terms.state, source: source, destination: destination)
        self.id = id
        self.source = source
        self.destination = destination
        self.terms = terms
    }

    private static func validateAmounts(
        source: TransferSide, destination: TransferSide, basis: ExchangeRateBasis?
    ) throws {
        if source.amount.currency == destination.amount.currency {
            guard basis == nil else { throw DomainValidationError.invalidValue("bilateral conversion basis") }
            guard try source.amount.adding(destination.amount).amount.isZero else {
                throw DomainValidationError.invalidValue("bilateral principal")
            }
            return
        }
        guard let basis,
            basis.pair == CurrencyPair(source: source.amount.currency, destination: destination.amount.currency)
        else { throw DomainValidationError.missingReference("bilateral conversion") }
        let converted = try MoneyCalculations.converted(source.amount.negated(), using: basis).money
        guard converted == destination.amount else {
            throw DomainValidationError.invalidValue("bilateral converted amount")
        }
    }

    private static func validateState(
        _ state: CrossSpaceTransferState, source: TransferSide, destination: TransferSide
    ) throws {
        let bothAcknowledged = source.acknowledged && destination.acknowledged
        switch state {
        case .complete:
            guard bothAcknowledged else { throw DomainValidationError.invalidState("unacknowledged bilateral result") }
        case .pending:
            guard !bothAcknowledged else {
                throw DomainValidationError.invalidState("acknowledged pending bilateral result")
            }
        case .conflict(let reason):
            guard DomainText.label(reason, maximumLength: 256) != nil else {
                throw DomainValidationError.invalidValue("bilateral conflict reason")
            }
        }
    }

    public func requireAuthority(_ revisions: [SpaceID: Revision]) throws {
        guard let sourceRevision = revisions[source.event.spaceID],
            let destinationRevision = revisions[destination.event.spaceID]
        else { throw DomainValidationError.missingReference("bilateral authority") }
        guard sourceRevision == source.accessRevision, destinationRevision == destination.accessRevision else {
            throw DomainValidationError.conflict
        }
    }

    /// Checks that two committed side events belong to this transfer: same identity and space as the
    /// references, financial effect, this transfer as correlation, outgoing source and incoming destination, and
    /// a principal movement equal to the side amount. A paired bilateral command must call it with both assembled
    /// events before it commits the two sides.
    public func requireSideEvents(source sourceEvent: LedgerEvent, destination destinationEvent: LedgerEvent) throws {
        try Self.requireSideEvent(sourceEvent, side: source, direction: .outgoing, transfer: id)
        try Self.requireSideEvent(destinationEvent, side: destination, direction: .incoming, transfer: id)
    }

    private static func requireSideEvent(
        _ event: LedgerEvent, side: TransferSide, direction: TransferDirection, transfer: EntityID<CrossSpaceTransfer>
    ) throws {
        guard event.id == side.event.id, event.metadata.spaceID == side.event.spaceID else {
            throw DomainValidationError.missingReference("bilateral side event")
        }
        guard event.metadata.state.hasFinancialEffect else {
            throw DomainValidationError.invalidState("bilateral side event")
        }
        guard case .bilateralSide(let correlation, let actual) = event.content.annotations.transferTopology,
            correlation == transfer
        else { throw DomainValidationError.invalidValue("bilateral correlation") }
        guard actual == direction else { throw DomainValidationError.invalidValue("bilateral side direction") }
        let principalIDs = Set(event.components.filter { $0.purpose == .transferPrincipal }.map(\.id))
        let principal = event.movements.filter { principalIDs.contains($0.component.id) }
        guard principal.count == 1, principal[0].amount == side.amount else {
            throw DomainValidationError.invalidValue("bilateral side amount")
        }
    }
}
