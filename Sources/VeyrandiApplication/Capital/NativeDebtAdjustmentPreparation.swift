import CryptoKit
public import Foundation
public import VeyrandiCore

/// Dated fees and rate changes are noncash changes of the debt plan. Each save uses its own identity.
public enum NativeDebtAdjustmentPreparation {
    // swiftlint:disable:next function_parameter_count
    public static func fee(
        _ amount: Money, date: FinancialDate, source: DebtPlan, operationID: UUID, read: FinancialEngineRead,
        deviceID: UUID, at instant: Date
    ) throws -> NativeDebtPrepared {
        try amount.requirePositive()
        guard date >= source.opened else { throw DomainValidationError.invalidValue("debt fee date") }
        // As for a rate change: a fee on or before the last settlement would change amounts that are settled.
        if let last = source.lastEffectiveSettlementDate, date <= last {
            throw DomainValidationError.debtBasisSettled
        }
        let fee = try DatedDebtFee(date: date, amount: amount)
        return try prepare(
            source: source, terms: source.terms, fees: source.fees + [fee], payload: "fee \(date) \(amount)",
            operationID: operationID, read: read, deviceID: deviceID, at: instant)
    }

    /// The new rate starts on the date. The rate before it stays, closed on the previous day. A new rate on the date
    /// of a term replaces it. A rate before the last term changes only up to the next term.
    public static func rate(  // swiftlint:disable:this function_parameter_count
        _ annualRate: ExactDecimal, effective: FinancialDate, termID: EntityID<DebtTerms>, source: DebtPlan,
        operationID: UUID, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeDebtPrepared {
        guard effective >= source.opened else { throw DomainValidationError.invalidValue("debt rate date") }
        if let last = source.lastEffectiveSettlementDate, effective <= last {
            throw DomainValidationError.debtBasisSettled
        }
        let metadata = try RecordMetadata(spaceID: source.debt.metadata.spaceID, createdAt: instant)
        var kept: [DebtTerms] = []
        var end = try DebtTerms.openEnd
        for term in source.terms where term.metadata.state.hasFinancialEffect {
            if term.effective.start >= effective {
                if term.effective.start > effective { end = min(end, try term.effective.start.adding(days: -1)) }
                if term.effective.start > effective { kept.append(term) }
            } else if term.effective.end >= effective {
                kept.append(
                    try .init(
                        id: term.id, metadata: term.metadata, debt: term.debt,
                        effective: .init(start: term.effective.start, end: effective.adding(days: -1)),
                        annualRate: term.annualRate))
            } else {
                kept.append(term)
            }
        }
        let new = try DebtTerms(
            id: termID, metadata: metadata, debt: .init(spaceID: metadata.spaceID, id: source.debt.id),
            effective: .init(start: effective, end: end), annualRate: annualRate)
        return try prepare(
            source: source, terms: (kept + [new]).sorted { $0.effective.start < $1.effective.start }, fees: source.fees,
            payload: "rate \(effective) \(annualRate.canonicalString)", operationID: operationID, read: read,
            deviceID: deviceID, at: instant)
    }

    // The source, the changed records, and the retry identity stay explicit at this boundary.
    // swiftlint:disable:next function_parameter_count
    private static func prepare(
        source: DebtPlan, terms: [DebtTerms], fees: [DatedDebtFee], payload: String, operationID: UUID,
        read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeDebtPrepared {
        guard read.ledger.capital.debts.contains(source), source.debt.metadata.state.isActive else {
            throw DomainValidationError.conflict
        }
        let plan = try DebtPlan(
            debt: source.debt, opened: source.opened, terms: terms, settlements: source.settlements, fees: fees,
            policy: source.policy, repayment: source.repayment, payoff: source.payoff)
        let values = [
            source.debt.id.rawValue.uuidString, String(source.debt.metadata.revision.rawValue), payload,
            operationID.uuidString, deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        let target = LedgerEntityReference.debt(.init(spaceID: source.debt.metadata.spaceID, id: source.debt.id))
        let command = try LedgerCommand(
            identity: .init(
                operationID: operationID,
                payloadDigest: SHA256.hash(data: try JSONEncoder().encode(values))
                    .map { String(format: "%02x", $0) }.joined(),
                expectedRevisions: [.init(target: target, revision: source.debt.metadata.revision)]),
            operations: [.debt(plan)], authorDeviceID: deviceID, detailedHistory: true)
        let trial = try read.ledger.applying(command, at: instant)
        guard let accepted = trial.book.capital.debts.first(where: { $0.debt.id == source.debt.id }) else {
            throw DomainValidationError.missingReference("prepared debt")
        }
        return .init(command: command, expectedBasis: read.basis, source: accepted)
    }
}
