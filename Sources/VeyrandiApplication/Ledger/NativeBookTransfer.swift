import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeTransferBook: Sendable {
    public let book: NativeLocalBook
    public let read: FinancialEngineRead
    public let authority: NativeSpaceAccessRecord?
    public init(book: NativeLocalBook, read: FinancialEngineRead, authority: NativeSpaceAccessRecord?) {
        self.book = book; self.read = read; self.authority = authority
    }
}

public protocol NativeBookTransfers: Sendable {
    func transferBooks(at instant: Date) async throws -> [NativeTransferBook]
    func commitTransfer(_ review: NativeBookTransfer, at now: Date) async throws
}

public struct NativeBookTransferSide: Sendable, Hashable {
    public let basis: CalculationReadBasis
    public let authority: NativeSpaceAccessRecord?
    public let command: LedgerCommand
    public let event: LedgerEvent
}

public struct NativeBookTransfer: Hashable, Sendable {
    public let correlation: CrossSpaceTransfer
    public let outgoing: NativeBookTransferSide
    public let incoming: NativeBookTransferSide
    public let instant: Date

    public struct Account: Sendable {
        public let read: FinancialEngineRead
        public let unit: AccountUnit
        public let authority: NativeSpaceAccessRecord?

        public init(read: FinancialEngineRead, unit: AccountUnit, authority: NativeSpaceAccessRecord?) throws {
            guard read.ledger.units.contains(unit), unit.metadata.state.isActive,
                read.ledger.accounts.contains(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
            else { throw DomainValidationError.missingReference("transfer account") }
            self.read = read; self.unit = unit; self.authority = authority
        }
    }

    public init(
        source: Account, destination: Account, amount: Money, received: Money, date: FinancialDate,
        device: UUID, at instant: Date
    ) throws {
        try amount.requirePositive()
        try received.requirePositive()
        try amount.require(currency: source.unit.currency)
        try received.require(currency: destination.unit.currency)
        let rate = try NativePurchaseRefund.returnedMoney(
            amount,
            credited: amount.currency == received.currency ? nil : received, currency: received.currency, on: date
        ).rate
        let id = EntityID<CrossSpaceTransfer>()
        outgoing = try Self.side(
            account: source, amount: amount.negated(), correlation: id, direction: .outgoing,
            stamp: (date, device, instant))
        incoming = try Self.side(
            account: destination, amount: received, correlation: id, direction: .incoming,
            stamp: (date, device, instant))
        correlation = try .init(
            id: id, source: Self.terms(outgoing), destination: Self.terms(incoming),
            terms: .init(disclosure: .init(permittedReaderSpaces: []), state: .complete, conversionBasis: rate))
        try correlation.requireSideEvents(source: outgoing.event, destination: incoming.event)
        self.instant = instant
    }

    private static func terms(_ side: NativeBookTransferSide) throws -> TransferSide {
        guard let principal = side.event.movements.first else {
            throw DomainValidationError.missingReference("transfer principal")
        }
        return try .init(
            event: .init(spaceID: side.basis.spaceID, id: side.event.id),
            command: .init(spaceID: side.basis.spaceID, id: .init(side.command.identity.operationID)),
            amount: principal.amount,
            accessRevision: .init(side.authority?.generation ?? 0), acknowledged: true)
    }

    private static func side(
        account: Account, amount: Money, correlation: EntityID<CrossSpaceTransfer>,
        direction: TransferDirection, stamp: (FinancialDate, UUID, Date)
    ) throws -> NativeBookTransferSide {
        let space = account.read.ledger.spaceID
        let metadata = try RecordMetadata(spaceID: space, createdAt: stamp.2)
        let component = try EventComponent(
            metadata: metadata, purpose: .transferPrincipal,
            amount: amount.isNegative ? amount.negated() : amount)
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: space, id: component.id),
            unit: account.unit, amount: amount)
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: stamp.0, recordedAt: stamp.2),
            content: .init(
                components: [component], movements: [movement],
                annotations: .init(transferTopology: .bilateralSide(correlation: correlation, direction: direction))))
        let bytes = try JSONEncoder().encode([
            correlation.rawValue.uuidString, event.id.rawValue.uuidString,
            account.unit.id.rawValue.uuidString, amount.amount.canonicalString,
        ])
        let digest = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(payloadDigest: digest), operations: [.event(event)],
            authorDeviceID: stamp.1, detailedHistory: true)
        _ = try account.read.ledger.applying(command, at: stamp.2)
        return .init(basis: account.read.basis, authority: account.authority, command: command, event: event)
    }
}
