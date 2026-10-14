import CryptoKit
public import Foundation
public import VeyrandiCore

/// A separate review assigns received cash to one currently accepted goal.
public struct NativeGoalAssignmentInput: Hashable, Sendable {
    public let goal: NativeGoalSource
    public let allocationID: EntityID<FundingAllocation>
    public let operationID: UUID
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public var source: FundingSource?

    public init(goal: NativeGoalSource, cutoff: FinancialDate, timeZoneIdentifier: String) {
        self.goal = goal; self.cutoff = cutoff; self.timeZoneIdentifier = timeZoneIdentifier
        allocationID = .init(); operationID = UUID(); source = nil
    }
    public init(
        restoringAllocationID: EntityID<FundingAllocation>, operationID: UUID, goal: NativeGoalSource,
        cutoff: FinancialDate, timeZoneIdentifier: String, source: FundingSource?
    ) throws {
        if case .accountUnit(let reference) = source { try reference.require(spaceID: goal.goal.metadata.spaceID) }
        self.goal = goal; allocationID = restoringAllocationID; self.operationID = operationID
        self.cutoff = cutoff; self.timeZoneIdentifier = timeZoneIdentifier; self.source = source
    }

}

public struct NativeGoalAssignmentPrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let review: ReceivedCashAssignment
    public init(command: LedgerCommand, expectedBasis: CalculationReadBasis, review: ReceivedCashAssignment) {
        self.command = command; self.expectedBasis = expectedBasis; self.review = review
    }
}

public enum NativeGoalAssignmentPreparation {
    public static func prepare(
        _ input: NativeGoalAssignmentInput, amount: Money, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeGoalAssignmentPrepared {
        let goal = input.goal.goal
        let target = input.goal.target
        guard goal.metadata.spaceID == read.ledger.spaceID else { throw DomainValidationError.scopeMismatch }
        guard goal.metadata.state.isActive, target.metadata.state.isActive,
            read.ledger.planning.goals.contains(goal), read.ledger.planning.targets.contains(target)
        else { throw DomainValidationError.conflict }
        guard let currency = target.definition.target?.currency else {
            throw DomainValidationError.missingReference("goal target currency")
        }
        try amount.require(currency: currency); try amount.requireEntryPrecision()
        guard let source = input.source else { throw DomainValidationError.missingReference("funding source") }
        try requireSource(source, currency: currency, book: read.ledger)
        let allocation = try FundingAllocation(
            id: input.allocationID, metadata: .init(spaceID: read.ledger.spaceID, createdAt: instant),
            target: goal.target, assignment: .init(money: amount, source: source))
        let review = try ReceivedCashAssignment(
            basis: read.basis, cutoff: input.cutoff, currency: currency, allocation: allocation,
            timeZoneIdentifier: input.timeZoneIdentifier)
        let command = try LedgerCommand(
            // The allocation is new. Dependency freshness is bound to the whole accepted generation.
            identity: .init(operationID: input.operationID, payloadDigest: digest(review, deviceID: deviceID)),
            operations: [.receivedCashAssignment(review)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(command: command, expectedBasis: read.basis, review: review)
    }

    private static func requireSource(_ source: FundingSource, currency: Currency, book: LedgerBook) throws {
        guard case .accountUnit(let reference) = source else { return }
        try reference.require(spaceID: book.spaceID)
        guard let unit = book.units.first(where: { $0.id == reference.id }), unit.metadata.state.isActive,
            let account = book.accounts.first(where: { $0.id == unit.account.id }),
            account.metadata.state.isActive, account.inclusion.liquidFunding
        else { throw DomainValidationError.invalidState("ineligible funding source") }
        try Money(.zero, currency: unit.currency).require(currency: currency)
    }

    private static func digest(_ review: ReceivedCashAssignment, deviceID: UUID) throws -> String {
        let source: String
        switch review.allocation.assignment.source {
        case .pool: source = "pool"
        case .accountUnit(let reference): source = reference.id.rawValue.uuidString
        }
        let values = [
            review.basis.spaceID.rawValue.uuidString, review.basis.principal.rawValue.uuidString,
            review.basis.storeID.uuidString, String(review.basis.storeGeneration.rawValue),
            String(review.basis.accessRevision.generation.rawValue), review.allocation.id.rawValue.uuidString,
            review.allocation.target.id.rawValue.uuidString, source, review.currency.code,
            review.allocation.assignment.money.amount.canonicalString,
            "\(review.cutoff.year)-\(review.cutoff.month)-\(review.cutoff.day)", review.timeZoneIdentifier,
            deviceID.uuidString, String(review.allocation.metadata.createdAt.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
