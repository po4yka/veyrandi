import CryptoKit
public import Foundation
public import VeyrandiCore

/// Incomplete debt input retains explicit original currency and policy; it never creates cash.
public struct NativeDebtInput: Hashable, Sendable {
    public let debtID: EntityID<Debt>
    public let operationID: UUID
    public let spaceID: SpaceID
    public let original: DebtPlan?
    public var name: String
    public var direction: DebtDirection?
    public var currency: Currency?
    public var opened: FinancialDate
    public var policy: DebtCalculationPolicy?

    public init(spaceID: SpaceID, opened: FinancialDate) {
        self.spaceID = spaceID; self.opened = opened
        debtID = .init(); operationID = UUID(); original = nil
        name = ""; direction = nil; currency = nil; policy = nil
    }
    public init(editing source: DebtPlan) throws {
        guard source.debt.metadata.state.isActive else { throw DomainValidationError.invalidState("inactive debt") }
        debtID = source.debt.id; operationID = UUID(); spaceID = source.debt.metadata.spaceID; original = source
        name = source.debt.definition.name; direction = source.debt.definition.direction
        currency = source.debt.definition.principal.currency; opened = source.opened; policy = source.policy
    }
}

public struct NativeDebtPrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let source: DebtPlan
    public init(command: LedgerCommand, expectedBasis: CalculationReadBasis, source: DebtPlan) {
        self.command = command; self.expectedBasis = expectedBasis; self.source = source
    }
}

public enum NativeDebtPreparation {
    public static func prepare(
        _ input: NativeDebtInput, principal: Money, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeDebtPrepared {
        guard input.spaceID == read.ledger.spaceID else { throw DomainValidationError.scopeMismatch }
        guard let currency = input.currency, let direction = input.direction, let policy = input.policy else {
            throw DomainValidationError.invalidValue("incomplete debt")
        }
        try principal.require(currency: currency)
        if let original = input.original {
            guard read.ledger.capital.debts.contains(original), original.debt.metadata.state.isActive,
                original.debt.id == input.debtID
            else { throw DomainValidationError.conflict }
        }
        let metadata = try RecordMetadata(
            spaceID: input.spaceID, createdAt: input.original?.debt.metadata.createdAt ?? instant, updatedAt: instant)
        let debt = try Debt(
            id: input.debtID, metadata: metadata,
            definition: .init(
                name: input.name, direction: direction, principal: principal,
                liabilityAccount: input.original?.debt.definition.liabilityAccount,
                repaymentTarget: input.original?.debt.definition.repaymentTarget))
        let plan = try DebtPlan(
            debt: debt, opened: input.opened, terms: input.original?.terms ?? [],
            settlements: input.original?.settlements ?? [], fees: input.original?.fees ?? [], policy: policy)
        let expected: [ExpectedLedgerRevision] =
            input.original.map {
                let target = LedgerEntityReference.debt(.init(spaceID: input.spaceID, id: input.debtID))
                let revision = ExpectedLedgerRevision(target: target, revision: $0.debt.metadata.revision)
                return [revision]
            } ?? []
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID,
                payloadDigest: digest(input, principal: principal, deviceID: deviceID, at: instant),
                expectedRevisions: expected),
            operations: [.debt(plan)], authorDeviceID: deviceID, detailedHistory: true)
        let trial = try read.ledger.applying(command, at: instant)
        guard let accepted = trial.book.capital.debts.first(where: { $0.debt.id == input.debtID }) else {
            throw DomainValidationError.missingReference("prepared debt")
        }
        return .init(command: command, expectedBasis: read.basis, source: accepted)
    }
    private static func digest(
        _ input: NativeDebtInput, principal: Money, deviceID: UUID, at instant: Date
    ) throws -> String {
        let policy = input.policy
        let values = [
            input.spaceID.rawValue.uuidString, input.debtID.rawValue.uuidString, input.name,
            input.direction?.rawValue ?? "", principal.currency.code, principal.amount.canonicalString,
            "\(input.opened.year)-\(input.opened.month)-\(input.opened.day)",
            policy?.dayCount.rawValue ?? "", String(describing: policy?.accrual),
            policy?.initialFees?.amount.canonicalString ?? "", policy?.initialFees?.currency.code ?? "",
            input.original.map { String($0.debt.metadata.revision.rawValue) } ?? "new",
            deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }

}
