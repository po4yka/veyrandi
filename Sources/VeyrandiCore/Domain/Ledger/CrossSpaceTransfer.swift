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
        if source.amount.currency == destination.amount.currency {
            guard try source.amount.adding(destination.amount).amount.isZero else {
                throw DomainValidationError.invalidValue("bilateral principal")
            }
        }
        if source.amount.currency != destination.amount.currency {
            guard let basis = terms.conversionBasis,
                basis.pair == CurrencyPair(source: source.amount.currency, destination: destination.amount.currency)
            else { throw DomainValidationError.missingReference("bilateral conversion") }
            let original = try source.amount.amount.negated()
            let converted = try Money(original.multiplied(by: basis.rate), currency: destination.amount.currency)
                .rounded()
            guard converted == destination.amount else {
                throw DomainValidationError.invalidValue("bilateral converted amount")
            }
        }
        guard terms.disclosure.permittedReaderSpaces.isSubset(of: [source.event.spaceID, destination.event.spaceID])
        else {
            throw DomainValidationError.scopeMismatch
        }
        guard terms.state != .complete || (source.acknowledged && destination.acknowledged) else {
            throw DomainValidationError.invalidState("unacknowledged bilateral result")
        }
        self.id = id
        self.source = source
        self.destination = destination
        self.terms = terms
    }

    public func requireAuthority(_ revisions: [SpaceID: Revision]) throws {
        guard revisions[source.event.spaceID] == source.accessRevision,
            revisions[destination.event.spaceID] == destination.accessRevision
        else { throw DomainValidationError.conflict }
    }
}
