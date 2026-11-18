import CryptoKit
public import Foundation
public import VeyrandiCore

/// One review moves held money to another envelope or period. Each side keeps its source and protection.
public struct NativeCashBudgetMoveInput: Hashable, Sendable {
    public let budget: NativeCashBudgetSource
    public let period: BudgetPeriod
    public let allocation: FundingAllocation
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public let useID: EntityID<FundingUse>
    public let destinationAllocationID: EntityID<FundingAllocation>
    public let operationID: UUID
    public var destinationBudget: NativeCashBudgetSource?
    public var destinationPeriod: BudgetPeriod?
    public var confirmedProtectedRelease = false

    public init(
        budget: NativeCashBudgetSource, period: BudgetPeriod, allocation: FundingAllocation,
        cutoff: FinancialDate, timeZoneIdentifier: String
    ) {
        self.budget = budget; self.period = period; self.allocation = allocation
        self.cutoff = cutoff; self.timeZoneIdentifier = timeZoneIdentifier
        useID = .init(); destinationAllocationID = .init(); operationID = UUID()
    }

    public init(
        restoringUseID useID: EntityID<FundingUse>, destinationAllocationID: EntityID<FundingAllocation>,
        operationID: UUID, budget: NativeCashBudgetSource, period: BudgetPeriod, allocation: FundingAllocation,
        cutoff: FinancialDate, timeZoneIdentifier: String, destinationBudget: NativeCashBudgetSource?,
        destinationPeriod: BudgetPeriod?, confirmedProtectedRelease: Bool
    ) throws {
        let space = budget.plan.budget.metadata.spaceID
        try period.metadata.require(spaceID: space); try allocation.metadata.require(spaceID: space)
        guard budget.plan.periods.contains(period), allocation.target.id == budget.target.id,
            allocation.period == period.definition.dates
        else { throw DomainValidationError.conflict }
        try destinationBudget?.plan.budget.metadata.require(spaceID: space)
        if let destinationPeriod {
            guard destinationBudget?.plan.periods.contains(destinationPeriod) == true else {
                throw DomainValidationError.conflict
            }
        }
        self.useID = useID; self.destinationAllocationID = destinationAllocationID; self.operationID = operationID
        self.budget = budget; self.period = period; self.allocation = allocation; self.cutoff = cutoff
        self.timeZoneIdentifier = timeZoneIdentifier; self.destinationBudget = destinationBudget
        self.destinationPeriod = destinationPeriod; self.confirmedProtectedRelease = confirmedProtectedRelease
    }

    /// A new review of the same move from the current records and the current financial day. The stored budget,
    /// period, and allocation can be older than the read, and Core refuses a review day that is not today. A
    /// source that no longer exists is a conflict; a destination that no longer exists is chosen again.
    public func startingFreshReview(
        read: FinancialEngineRead, cutoff: FinancialDate, timeZoneIdentifier: String
    ) throws -> Self {
        let sources = NativeCashBudgetFunding.sources(in: read.ledger)
        func current(_ old: NativeCashBudgetSource) -> NativeCashBudgetSource? {
            sources.first { $0.plan.budget.id == old.plan.budget.id }
        }
        guard let budget = current(budget),
            let period = budget.plan.periods.first(where: { $0.id == self.period.id }),
            let allocation = read.ledger.planning.allocations.first(where: { $0.id == self.allocation.id })
        else { throw DomainValidationError.conflict }
        let destination = destinationBudget.flatMap(current)
        let destinationPeriod = destinationPeriod.flatMap { old in
            destination?.plan.periods.first { $0.id == old.id }
        }
        return try .init(
            restoringUseID: useID, destinationAllocationID: destinationAllocationID, operationID: UUID(),
            budget: budget, period: period, allocation: allocation, cutoff: cutoff,
            timeZoneIdentifier: timeZoneIdentifier, destinationBudget: destination,
            destinationPeriod: destination == nil ? nil : destinationPeriod, confirmedProtectedRelease: false)
    }
}

/// Before and after values for one move. Cash and spending do not change, so they are not figures here.
public struct NativeCashBudgetMovePreview: Hashable, Sendable {
    public let sourceBefore: Money
    public let sourceAfter: Money
    public let destinationBefore: Money
    public let destinationAfter: Money
    /// New distance to the source target after the move. Nil means that the move opens no new gap.
    public let newShortfall: Money?
    public let protectedSource: Bool
    public let breachesMinimumReserve: Bool
    public let backingShortage: Money
}

public struct NativeCashBudgetMovePrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let review: ReviewedFundingMove
}

public enum NativeCashBudgetMovePreparation {
    public static func preview(
        _ input: NativeCashBudgetMoveInput, amount: Money, read: FinancialEngineRead
    ) throws -> NativeCashBudgetMovePreview {
        let (destination, destinationPeriod) = try validated(input, amount: amount, read: read)
        let source = input.budget
        let run = try NativeCashBudgetFunding.run(
            currency: source.plan.budget.definition.currency, read: read, cutoff: input.cutoff)
        guard let outstanding = run.outstanding[input.allocation.id], amount.amount <= outstanding.amount else {
            throw DomainValidationError.outOfRange("funding move amount")
        }
        let sourceBefore = try NativeCashBudgetFunding.held(source, period: input.period, run: run)
        let destinationBefore = try NativeCashBudgetFunding.held(destination, period: destinationPeriod, run: run)
        let sameTarget = destination.target.id == source.target.id
        return try .init(
            sourceBefore: sourceBefore, sourceAfter: sourceBefore.subtracting(amount),
            destinationBefore: destinationBefore, destinationAfter: destinationBefore.adding(amount),
            newShortfall: newShortfall(input, amount: amount, run: run),
            protectedSource: input.allocation.assignment.protected,
            breachesMinimumReserve: !sameTarget && breaches(source, amount: amount, run: run),
            backingShortage: run.shortage)
    }

    /// Protection stays with the money, so an unprotected source cannot enter a protected envelope.
    public static func destinations(
        for input: NativeCashBudgetMoveInput, in book: LedgerBook
    ) -> [NativeCashBudgetSource] {
        NativeCashBudgetFunding.sources(in: book, currency: input.budget.plan.budget.definition.currency).filter {
            input.allocation.assignment.protected || $0.target.definition.purpose != .protectedReserve
        }
    }

    public static func prepare(
        _ input: NativeCashBudgetMoveInput, amount: Money, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeCashBudgetMovePrepared {
        let (destination, destinationPeriod) = try validated(input, amount: amount, read: read)
        let space = read.ledger.spaceID
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let target = ScopedReference<FundingTarget>(spaceID: space, id: destination.target.id)
        let use = try FundingUse(
            id: input.useID, metadata: metadata, allocation: .init(spaceID: space, id: input.allocation.id),
            money: amount, kind: .reassigned(target, confirmedProtectedRelease: input.confirmedProtectedRelease))
        let allocation = try FundingAllocation(
            id: input.destinationAllocationID, metadata: metadata, target: target,
            assignment: .init(
                money: amount, source: input.allocation.assignment.source,
                protected: input.allocation.assignment.protected),
            period: destinationPeriod.definition.dates)
        let review = try ReviewedFundingMove(
            basis: read.basis, cutoff: input.cutoff, currency: amount.currency,
            sourceBudget: .init(spaceID: space, id: input.budget.plan.budget.id),
            sourcePeriod: .init(spaceID: space, id: input.period.id),
            destinationBudget: .init(spaceID: space, id: destination.plan.budget.id),
            destinationPeriod: .init(spaceID: space, id: destinationPeriod.id),
            use: use, destination: allocation, timeZoneIdentifier: input.timeZoneIdentifier)
        let command = try LedgerCommand(
            identity: .init(operationID: input.operationID, payloadDigest: digest(review, deviceID: deviceID)),
            operations: [.reviewedFundingMove(review)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(command: command, expectedBasis: read.basis, review: review)
    }

    private static func validated(
        _ input: NativeCashBudgetMoveInput, amount: Money, read: FinancialEngineRead
    ) throws -> (NativeCashBudgetSource, BudgetPeriod) {
        let owner = input.budget
        guard owner.plan.budget.metadata.spaceID == read.ledger.spaceID else {
            throw DomainValidationError.scopeMismatch
        }
        guard let destination = input.destinationBudget, let destinationPeriod = input.destinationPeriod else {
            throw DomainValidationError.missingReference("funding move destination")
        }
        guard read.ledger.planning.budgets.contains(owner.plan), read.ledger.planning.targets.contains(owner.target),
            read.ledger.planning.budgets.contains(destination.plan),
            read.ledger.planning.targets.contains(destination.target),
            read.ledger.planning.allocations.contains(input.allocation),
            owner.plan.periods.contains(input.period), destination.plan.periods.contains(destinationPeriod),
            destinationPeriod.id != input.period.id
        else { throw DomainValidationError.conflict }
        try amount.require(currency: owner.plan.budget.definition.currency)
        try amount.require(currency: destination.plan.budget.definition.currency)
        try amount.requirePositive(); try amount.requireEntryPrecision()
        return (destination, destinationPeriod)
    }

    private static func newShortfall(
        _ input: NativeCashBudgetMoveInput, amount: Money, run: FundingRun
    ) throws -> Money? {
        guard let target = input.budget.target.definition.target else { return nil }
        // Money moved to an earlier period of this target is still held through the source period.
        if input.destinationBudget?.target.id == input.budget.target.id,
            let destination = input.destinationPeriod,
            destination.definition.dates.start <= input.period.definition.dates.start
        {
            return nil
        }
        let before = try NativeCashBudgetFunding.heldThrough(input.budget, period: input.period, run: run)
        let after = try before.subtracting(amount)
        let gapBefore = try target.subtracting(before)
        let gapAfter = try target.subtracting(after)
        guard gapAfter.isPositive else { return nil }
        let opened = gapBefore.isPositive ? try gapAfter.subtracting(gapBefore) : gapAfter
        return opened.isPositive ? opened : nil
    }

    private static func breaches(_ source: NativeCashBudgetSource, amount: Money, run: FundingRun) throws -> Bool {
        guard let minimum = source.target.definition.minimumReserve else { return false }
        let before = try NativeCashBudgetFunding.heldTotal(source, run: run)
        let floor = before.amount < minimum.amount ? before : minimum
        return try before.subtracting(amount).amount < floor.amount
    }

    private static func digest(_ review: ReviewedFundingMove, deviceID: UUID) throws -> String {
        let confirmed: Bool
        if case .reassigned(_, let value) = review.use.kind { confirmed = value } else { confirmed = false }
        let values = [
            review.basis.spaceID.rawValue.uuidString, review.basis.principal.rawValue.uuidString,
            review.basis.storeID.uuidString, String(review.basis.storeGeneration.rawValue),
            String(review.basis.accessRevision.generation.rawValue), review.sourceBudget.id.rawValue.uuidString,
            review.sourcePeriod.id.rawValue.uuidString, review.destinationBudget.id.rawValue.uuidString,
            review.destinationPeriod.id.rawValue.uuidString, review.use.id.rawValue.uuidString,
            review.use.allocation.id.rawValue.uuidString, review.destination.id.rawValue.uuidString,
            review.destination.target.id.rawValue.uuidString, review.currency.code,
            review.use.money.amount.canonicalString, String(confirmed),
            "\(review.cutoff.year)-\(review.cutoff.month)-\(review.cutoff.day)", review.timeZoneIdentifier,
            deviceID.uuidString, String(review.use.metadata.createdAt.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
