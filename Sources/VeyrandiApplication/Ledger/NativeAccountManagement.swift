import CryptoKit
public import Foundation
public import VeyrandiCore

/// The account page More menu: totals, archive, a currency unit, reconcile and order. Each change keeps the records.
public enum NativeAccountManagement {
    public struct Reconciliation: Hashable, Sendable {
        /// The book balance at the cutoff.
        public let ledger: Money
        /// Statement minus book balance.
        public let difference: Money
        /// One adjustment record for a nonzero difference; nil when the balances agree.
        public let command: LedgerCommand?
    }

    // The reviewed intent, its source and its retry identity stay explicit at this boundary.
    // swiftlint:disable function_parameter_count

    public static func setInTotals(
        _ included: Bool, account id: EntityID<Account>, book: LedgerBook, deviceID: UUID, operationID: UUID,
        at instant: Date
    ) throws -> LedgerCommand {
        let account = try active(id, in: book)
        guard account.inclusion.inTotals != included else {
            throw DomainValidationError.invalidValue("account totals unchanged")
        }
        let changed = try Account(
            id: account.id, metadata: updated(account.metadata, state: .active, at: instant), name: account.name,
            type: account.type,
            inclusion: .init(liquidFunding: account.inclusion.liquidFunding, inTotals: included),
            expiry: account.expiry)
        return try command(
            "totals \(included)", [.account(changed)], expected: [expected(account, book)], book: book,
            deviceID: deviceID, operationID: operationID, at: instant)
    }

    public static func archive(
        _ id: EntityID<Account>, book: LedgerBook, deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        try change(id, to: .archived, book: book, deviceID: deviceID, operationID: operationID, at: instant)
    }

    public static func restore(
        _ id: EntityID<Account>, book: LedgerBook, deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        try change(id, to: .active, book: book, deviceID: deviceID, operationID: operationID, at: instant)
    }

    /// A new currency of the account starts at zero on `opened`.
    public static func addUnit(
        _ currency: Currency, to id: EntityID<Account>, opened: FinancialDate, unitID: EntityID<AccountUnit>,
        book: LedgerBook, deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        let account = try active(id, in: book)
        // The command adds records only, so it expects no revision; a duplicate currency still conflicts.
        guard !book.units.contains(where: { $0.account.id == id && $0.currency == currency }) else {
            throw DomainValidationError.invalidValue("account currency exists")
        }
        let metadata = try RecordMetadata(spaceID: book.spaceID, createdAt: instant)
        let unit = try AccountUnit(
            id: unitID, metadata: metadata, account: .init(spaceID: book.spaceID, id: account.id), currency: currency)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("0", currency: currency), date: opened)
        return try command(
            "unit \(currency.code) \(unitID.rawValue.uuidString)", [.unit(unit), .opening(opening)],
            expected: [], book: book, deviceID: deviceID, operationID: operationID, at: instant)
    }

    public static func reconcile(
        _ unit: ScopedReference<AccountUnit>, asOf cutoff: FinancialDate, statement: Money, book: LedgerBook,
        deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> Reconciliation {
        try unit.require(spaceID: book.spaceID)
        let check = try book.reconcile(unit: unit, asOf: cutoff, statement: statement, at: instant)
        let command = try book.reconciliationAdjustment(check, at: instant).map { event in
            try Self.command(
                "reconcile \(unit.id.rawValue.uuidString) \(statement.amount.canonicalString)", [.event(event)],
                expected: [], book: book, deviceID: deviceID, operationID: operationID, at: instant)
        }
        return .init(ledger: check.ledger, difference: try check.difference, command: command)
    }

    public static func reorder(
        _ ids: [EntityID<Account>], book: LedgerBook, deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        guard ids.count == book.accounts.count, Set(ids) == Set(book.accounts.map(\.id)) else {
            throw DomainValidationError.invalidValue("account order")
        }
        return try command(
            "order " + ids.map(\.rawValue.uuidString).joined(separator: " "), [.reorderAccounts(ids)],
            expected: book.accounts.map { expected($0, book) }, book: book, deviceID: deviceID,
            operationID: operationID, at: instant)
    }

    // swiftlint:enable function_parameter_count

    private static func change(
        _ id: EntityID<Account>, to state: LifecycleState, book: LedgerBook, deviceID: UUID, operationID: UUID,
        at instant: Date
    ) throws -> LedgerCommand {
        guard let account = book.accounts.first(where: { $0.id == id }) else {
            throw DomainValidationError.missingReference("account")
        }
        let from: LifecycleState = state == .archived ? .active : .archived
        guard account.metadata.state == from else { throw DomainValidationError.invalidState("account state") }
        let units = book.units.filter { $0.account.id == id && $0.metadata.state == from }
        let operations: [LedgerCommandOperation] =
            [
                .account(
                    try Account(
                        id: account.id, metadata: updated(account.metadata, state: state, at: instant),
                        name: account.name, type: account.type, inclusion: account.inclusion,
                        expiry: account.expiry))
            ]
            + (try units.map { unit -> LedgerCommandOperation in
                .unit(
                    try AccountUnit(
                        id: unit.id, metadata: updated(unit.metadata, state: state, at: instant), account: unit.account,
                        currency: unit.currency))
            })
        let unitRevisions = units.map {
            ExpectedLedgerRevision(
                target: .unit(.init(spaceID: book.spaceID, id: $0.id)), revision: $0.metadata.revision)
        }
        return try command(
            "state \(state)", operations, expected: [expected(account, book)] + unitRevisions, book: book,
            deviceID: deviceID, operationID: operationID, at: instant)
    }

    private static func active(_ id: EntityID<Account>, in book: LedgerBook) throws -> Account {
        guard let account = book.accounts.first(where: { $0.id == id }) else {
            throw DomainValidationError.missingReference("account")
        }
        guard account.metadata.state.isActive else { throw DomainValidationError.invalidState("account state") }
        return account
    }

    private static func updated(_ metadata: RecordMetadata, state: LifecycleState, at instant: Date) throws
        -> RecordMetadata
    {
        try RecordMetadata(
            spaceID: metadata.spaceID, revision: metadata.revision, createdAt: metadata.createdAt,
            updatedAt: max(instant, metadata.updatedAt), state: state)
    }

    private static func expected(_ account: Account, _ book: LedgerBook) -> ExpectedLedgerRevision {
        .init(target: .account(.init(spaceID: book.spaceID, id: account.id)), revision: account.metadata.revision)
    }

    private static func command(
        _ intent: String, _ operations: [LedgerCommandOperation], expected: [ExpectedLedgerRevision],
        book: LedgerBook, deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> LedgerCommand {
        let values =
            [
                "account", intent, book.spaceID.rawValue.uuidString, deviceID.uuidString,
                String(instant.timeIntervalSinceReferenceDate),
            ] + expected.map { String(reflecting: $0) }
        let digest = SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: operations, authorDeviceID: deviceID)
        _ = try book.applying(command, at: instant)
        return command
    }
}
