public import Foundation
public import VeyrandiCore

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
    public var annualRate: ExactDecimal?
    public var repayment: DebtRepaymentTerms = .none
    public var linkedUnit: ScopedReference<AccountUnit>?
    private let firstTermID: EntityID<DebtTerms>

    public init(spaceID: SpaceID, opened: FinancialDate, currency: Currency? = nil) {
        self.spaceID = spaceID; self.opened = opened
        debtID = .init(); operationID = UUID(); original = nil; firstTermID = .init()
        name = ""; direction = .owed; self.currency = currency
        policy = .init(dayCount: .actual365, accrual: .interestFree)
    }
    public init(editing source: DebtPlan) throws {
        guard source.debt.metadata.state.isActive else { throw DomainValidationError.invalidState("inactive debt") }
        debtID = source.debt.id; operationID = UUID(); spaceID = source.debt.metadata.spaceID; original = source
        name = source.debt.definition.name; direction = source.debt.definition.direction
        currency = source.debt.definition.principal.currency; opened = source.opened; policy = source.policy
        repayment = source.repayment; linkedUnit = source.debt.definition.liabilityAccount
        let terms = source.terms.filter { $0.metadata.state.hasFinancialEffect }
        annualRate = terms.count == 1 ? terms[0].annualRate : nil
        firstTermID = terms.first?.id ?? .init()
    }
    public mutating func selectCurrency(_ value: Currency?) {
        guard value != currency else { return }
        currency = value
        linkedUnit = nil
    }

    public var isNew: Bool { original == nil }
    public var originalPrincipal: Money? { original?.debt.definition.principal }
    public var isSettled: Bool {
        original?.settlements.contains { $0.settlement.metadata.state.hasFinancialEffect } ?? false
    }
    public func continued(among debts: [DebtPlan]) -> Self {
        var fresh: Self
        if let original {
            guard let value = Self.value(editing: debts.first { $0.debt.id == original.debt.id } ?? original) else {
                return self
            }
            fresh = value
        } else {
            fresh = Self(spaceID: spaceID, opened: opened)
        }
        fresh.name = name; fresh.direction = direction; fresh.currency = currency; fresh.opened = opened
        fresh.policy = policy; fresh.annualRate = annualRate; fresh.repayment = repayment; fresh.linkedUnit = linkedUnit
        return fresh
    }
    public var hasRateHistory: Bool {
        (original?.terms.filter { $0.metadata.state.hasFinancialEffect }.count ?? 0) > 1
    }
    func resolvedTerms(accrual: DebtAccrualPolicy, metadata: RecordMetadata) throws -> [DebtTerms] {
        guard accrual == .datedTerms, !hasRateHistory else { return original?.terms ?? [] }
        guard let annualRate else { throw DomainValidationError.invalidValue("debt annual rate") }
        let term = try DebtTerms(
            id: firstTermID, metadata: metadata, debt: .init(spaceID: spaceID, id: debtID),
            effective: .init(start: opened, end: DebtTerms.openEnd), annualRate: annualRate)
        return (original?.terms ?? []).filter { $0.id != firstTermID } + [term]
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
    private static func requireUnchangedSettledBasis(
        of original: DebtPlan, input: NativeDebtInput, principal: Money, direction: DebtDirection,
        policy: DebtCalculationPolicy
    ) throws {
        guard original.lastEffectiveSettlementDate != nil else { return }
        let definition = original.debt.definition
        let terms = original.terms.filter { $0.metadata.state.hasFinancialEffect }
        let sameRate =
            policy.accrual == .interestFree || input.hasRateHistory
            || terms.first?.annualRate == input.annualRate
        guard definition.principal == principal, definition.direction == direction,
            definition.liabilityAccount == input.linkedUnit, original.opened == input.opened,
            original.policy == policy, sameRate
        else { throw DomainValidationError.debtBasisSettled }
    }

    public static func prepare(
        _ input: NativeDebtInput, principal: Money, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeDebtPrepared {
        guard input.spaceID == read.ledger.spaceID else { throw DomainValidationError.scopeMismatch }
        guard let currency = input.currency, let direction = input.direction, let policy = input.policy else {
            throw DomainValidationError.invalidValue("incomplete debt")
        }
        try principal.require(currency: currency)
        try requireLinkedUnit(input, currency: currency, read: read)
        if let original = input.original {
            guard read.ledger.capital.debts.contains(original), original.debt.metadata.state.isActive,
                original.debt.id == input.debtID
            else { throw DomainValidationError.conflict }
            try requireUnchangedSettledBasis(
                of: original, input: input, principal: principal, direction: direction, policy: policy)
        }
        let metadata = try RecordMetadata(
            spaceID: input.spaceID, createdAt: input.original?.debt.metadata.createdAt ?? instant, updatedAt: instant)
        let debt = try Debt(
            id: input.debtID, metadata: metadata,
            definition: .init(
                name: input.name, direction: direction, principal: principal,
                liabilityAccount: input.linkedUnit,
                repaymentTarget: input.original?.debt.definition.repaymentTarget))
        let plan = try DebtPlan(
            debt: debt, opened: input.opened, terms: input.resolvedTerms(accrual: policy.accrual, metadata: metadata),
            settlements: input.original?.settlements ?? [], fees: input.original?.fees ?? [], policy: policy,
            repayment: input.repayment, payoff: input.original?.payoff)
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
    private static func requireLinkedUnit(
        _ input: NativeDebtInput, currency: Currency, read: FinancialEngineRead
    ) throws {
        guard let linked = input.linkedUnit, linked != input.original?.debt.definition.liabilityAccount else { return }
        guard let unit = read.ledger.units.first(where: { $0.id == linked.id }), unit.currency == currency,
            unit.metadata.state.isActive,
            read.ledger.accounts.contains(where: {
                $0.id == unit.account.id && $0.type == .credit && $0.metadata.state.isActive
            })
        else { throw DomainValidationError.invalidState("debt linked account unavailable") }
    }
    private static func digest(
        _ input: NativeDebtInput, principal: Money, deviceID: UUID, at instant: Date
    ) throws -> String {
        let policy = input.policy
        let terms: [String] = [
            input.annualRate?.canonicalString ?? "", input.repayment.minimum?.amount.canonicalString ?? "",
            String(input.repayment.priority), String(describing: input.repayment.pause),
            input.linkedUnit?.id.rawValue.uuidString ?? "",
        ]
        let values: [String] =
            terms + [
                input.spaceID.rawValue.uuidString, input.debtID.rawValue.uuidString, input.name,
                input.direction?.rawValue ?? "", principal.currency.code, principal.amount.canonicalString,
                "\(input.opened.year)-\(input.opened.month)-\(input.opened.day)",
                policy?.dayCount.rawValue ?? "", String(describing: policy?.accrual),
                policy?.initialFees?.amount.canonicalString ?? "", policy?.initialFees?.currency.code ?? "",
                input.original.map { String($0.debt.metadata.revision.rawValue) } ?? "new",
                deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
            ]
        return try CommandFingerprint.digest(values)
    }

}

public enum NativeDebtRateInput {
    public static func parse(_ text: String, localeIdentifier: String) throws -> ExactDecimal {
        let percent = try NativeLocalizedDecimalInput.parse(
            text, maximumFractionDigits: 6, localeIdentifier: localeIdentifier)
        let fraction = NSDecimalNumber(decimal: percent.decimalValue).multiplying(byPowerOf10: -2)
        let value = try ExactDecimal(fraction.stringValue)
        guard !value.isNegative else { throw DomainValidationError.outOfRange("debt rate") }
        return value
    }
    public static func percentText(_ value: ExactDecimal, localeIdentifier: String) -> String {
        NSDecimalNumber(decimal: value.decimalValue).multiplying(byPowerOf10: 2).decimalValue.formatted(
            .number.locale(Locale(identifier: localeIdentifier)).grouping(.never).precision(.fractionLength(0...6)))
    }
}
