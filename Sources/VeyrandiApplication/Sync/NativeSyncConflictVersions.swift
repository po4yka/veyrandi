import CryptoKit
import Foundation
public import VeyrandiCore

public struct NativeSyncConflictVersions: Hashable, Sendable {
    public enum Status: Hashable, Sendable { case different, same, unsupported, incompatibleCategory, applied }

    public struct Pair<Value: Hashable & Sendable>: Hashable, Sendable {
        public let current: Value?
        public let rejected: Value?
    }

    public struct Opening: Hashable, Sendable {
        public let account: String
        public let opening: AccountOpening
        public let balance: LedgerUnitBalance

        init(_ value: AccountOpening, in book: LedgerBook, through day: FinancialDate) throws {
            guard let unit = book.units.first(where: { $0.id == value.accountUnit.id }),
                let owner = book.accounts.first(where: { $0.id == unit.account.id })
            else { throw NativeSyncError.damaged }
            account = owner.name
            opening = value
            balance = try book.balance(for: value.accountUnit, asOf: day)
        }
    }

    public let command: NativeSyncCommand
    public let basis: CalculationReadBasis
    public let membership: NativeSpaceAccessRecord?
    public private(set) var proposal: LedgerCommand?
    public private(set) var status: Status = .unsupported
    public private(set) var records: [Pair<LedgerEvent>] = []
    public private(set) var accounts: [Pair<Account>] = []
    public private(set) var openings: [Pair<Opening>] = []
    public private(set) var places: [Pair<Place>] = []
    public private(set) var payees: [Pair<Counterparty>] = []

    public init(
        command: NativeSyncCommand, decoded: LedgerCommand, read: FinancialEngineRead,
        membership: NativeSpaceAccessRecord?
    ) throws {
        guard command.operationID == decoded.identity.operationID else { throw NativeSyncError.damaged }
        self.command = command
        self.basis = read.basis
        self.membership = membership
        let current = read.ledger
        let id = Self.decisionID(store: read.basis.storeID, conflict: command.operationID)
        if let receipt = current.receipt(for: id) {
            guard receipt.command.operations == decoded.operations,
                receipt.command.identity.payloadDigest == decoded.identity.payloadDigest,
                receipt.command.authorDeviceID == decoded.authorDeviceID
            else { throw NativeSyncError.operationConflict }
            status = .applied
            return
        }
        guard decoded.agentReceipt == nil, Self.supports(decoded.operations) else { return }
        let proposed: LedgerCommand
        let applied: LedgerBook
        do {
            proposed = try current.rebased(decoded, operationID: id)
            applied = try current.previewing(proposed, committedAt: command.committedAt)
        } catch let error as DomainValidationError where error == .incompatibleCategory {
            status = .incompatibleCategory
            records = decoded.operations.compactMap { operation in
                guard case .event(let event) = operation else { return nil }
                return .init(current: current.event(id: event.id), rejected: event)
            }
            return
        } catch DomainValidationError.invalidState, DomainValidationError.missingReference {
            return
        } catch DomainValidationError.expired {
            return
        }
        for target in try current.commandTargets(decoded) {
            try compare(target, current: current, applied: applied)
        }
        let same = records.isEmpty && accounts.isEmpty && openings.isEmpty && places.isEmpty && payees.isEmpty
        proposal = same ? nil : proposed
        status = same ? .same : .different
    }

    private mutating func compare(
        _ target: LedgerEntityReference, current: LedgerBook, applied: LedgerBook
    ) throws {
        switch target {
        case .event(let reference):
            guard let after = applied.event(id: reference.id) else { throw NativeSyncError.damaged }
            if try !current.matchesRebasedEvent(after) {
                records.append(.init(current: current.event(id: reference.id), rejected: after))
            }
        case .account(let reference):
            let before = current.accounts.first { $0.id == reference.id }
            let after = applied.accounts.first { $0.id == reference.id }
            if Self.accountChanged(before, after) { accounts.append(.init(current: before, rejected: after)) }
        case .opening(let reference):
            if let pair = try Self.compare(reference.id, current: current, applied: applied) {
                openings.append(pair)
            }
        default:
            try compareRelated(target, current: current.catalog, applied: applied.catalog)
        }
    }

    private mutating func compareRelated(
        _ target: LedgerEntityReference, current: LedgerCatalog, applied: LedgerCatalog
    ) throws {
        switch target {
        case .place(let reference):
            let before = current.places.first { $0.id == reference.id }
            guard let after = applied.places.first(where: { $0.id == reference.id }) else {
                throw NativeSyncError.damaged
            }
            if before?.name != after.name || before?.location != after.location || before?.address != after.address
                || before?.metadata.state != after.metadata.state
            {
                places.append(.init(current: before, rejected: after))
            }
        case .counterparty(let reference):
            let before = current.counterparties.first { $0.id == reference.id }
            guard let after = applied.counterparties.first(where: { $0.id == reference.id }) else {
                throw NativeSyncError.damaged
            }
            if before?.name != after.name || before?.roles != after.roles
                || before?.metadata.state != after.metadata.state
            {
                payees.append(.init(current: before, rejected: after))
            }
        default: throw NativeSyncError.damaged
        }
    }

    private static func supports(_ operations: [LedgerCommandOperation]) -> Bool {
        let events = operations.compactMap { operation -> LedgerEvent? in
            if case .event(let event) = operation { return event }
            return nil
        }
        return operations.allSatisfy { operation in
            switch operation {
            case .event, .account, .opening, .trashEvents, .restore: true
            case .place(let place): events.contains { $0.content.annotations.place?.id == place.id }
            case .counterparty(let payee):
                events.contains { event in event.components.contains { $0.counterparty?.id == payee.id } }
            default: false
            }
        }
    }

    public func displayedPayees(of event: LedgerEvent, catalog: LedgerCatalog, rejected: Bool)
        -> [(component: EventComponent, name: String)]
    {
        event.components.compactMap { component in
            guard let reference = component.counterparty else { return nil }
            let related = payees.lazy.compactMap { rejected ? $0.rejected : $0.current }
            guard
                let value = related.first(where: { $0.id == reference.id })
                    ?? catalog.counterparties.first(where: { $0.id == reference.id })
            else { return nil }
            return (component, value.name)
        }
    }

    public static func displayedMovements(of event: LedgerEvent) -> [AccountMovement] {
        event.movements.count > 1 || !event.content.conversionRates.isEmpty ? event.movements : []
    }

    private static func accountChanged(_ before: Account?, _ after: Account?) -> Bool {
        before?.name != after?.name || before?.type != after?.type || before?.inclusion != after?.inclusion
            || before?.expiry != after?.expiry || before?.metadata.state != after?.metadata.state
    }

    private static func compare(
        _ id: EntityID<AccountOpening>, current: LedgerBook, applied: LedgerBook
    ) throws -> Pair<Opening>? {
        let before = current.openings.first { $0.id == id }
        guard let after = applied.openings.first(where: { $0.id == id }) else { throw NativeSyncError.damaged }
        guard
            before?.amount != after.amount || before?.date != after.date || before?.accountUnit != after.accountUnit
                || before?.metadata.state != after.metadata.state
        else { return nil }
        let cutoff = max(before?.date ?? after.date, after.date)
        return try .init(
            current: before.map { try Opening($0, in: current, through: cutoff) },
            rejected: Opening(after, in: applied, through: cutoff))
    }

    private static func decisionID(store: UUID, conflict: UUID) -> UUID {
        let seed = Data("veyrandi-sync-choice-1/\(store.uuidString)/\(conflict.uuidString)".utf8)
        return SHA256.hash(data: seed).withUnsafeBytes { UUID(uuid: $0.load(as: uuid_t.self)) }
    }
}
