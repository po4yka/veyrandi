import CryptoKit
public import Foundation
public import VeyrandiCore

/// The contributions of one goal, each with its releases, and the suggested contribution of the current month.
public enum NativeGoalContributions {
    public struct Entry: Hashable, Sendable, Identifiable {
        public let allocation: FundingAllocation
        /// The active releases, oldest first.
        public let releases: [FundingUse]
        /// The assigned amount less the active releases and uses.
        public let remaining: Money
        public var id: EntityID<FundingAllocation> { allocation.id }
        /// True when the last release has a reason and nothing remains: the person reversed the contribution.
        public var isReversed: Bool { remaining.isZero && releases.last?.reason != nil }
    }

    /// A monthly goal suggests its amount once for each month. It is not money until a reviewed assignment accepts it.
    public struct Suggestion: Hashable, Sendable {
        public let amount: Money
        public let month: FinancialDateRange
    }

    /// The active contributions of the goal, newest first.
    public static func history(of goal: NativeGoalSource, in book: LedgerBook) -> [Entry] {
        let allocations = book.planning.allocations.filter {
            $0.target == goal.goal.target && $0.metadata.state.hasFinancialEffect
        }
        return allocations.compactMap { allocation -> Entry? in
            let uses = book.planning.uses.filter { $0.allocation.id == allocation.id }
            guard let remaining = try? allocation.remaining(after: uses) else { return nil }
            let releases = uses.filter {
                guard $0.metadata.state.hasFinancialEffect, case .released = $0.kind else { return false }
                return true
            }
            .sorted { $0.metadata.createdAt < $1.metadata.createdAt }
            return .init(allocation: allocation, releases: releases, remaining: remaining)
        }
        .sorted { $0.allocation.metadata.createdAt > $1.allocation.metadata.createdAt }
    }

    /// The monthly amount for the month of `today`, unless an active contribution already accepted that month.
    public static func suggestion(
        for goal: NativeGoalSource, in book: LedgerBook, today: FinancialDate
    ) -> Suggestion? {
        guard goal.goal.metadata.state.isActive, goal.target.metadata.state.isActive,
            case .recurringContribution(let amount, 1) = goal.target.definition.policy,
            let month = try? month(of: today)
        else { return nil }
        let accepted = book.planning.allocations.contains {
            $0.target == goal.goal.target && $0.metadata.state.hasFinancialEffect && $0.period == month
        }
        return accepted ? nil : .init(amount: amount, month: month)
    }

    /// The first to the last day of the month of `day`.
    public static func month(of day: FinancialDate) throws -> FinancialDateRange {
        let first = try FinancialDate(year: day.year, month: day.month, day: 1)
        let next =
            day.month == 12
            ? try FinancialDate(year: day.year + 1, month: 1, day: 1)
            : try FinancialDate(year: day.year, month: day.month + 1, day: 1)
        return try .init(start: first, end: next.adding(days: -1))
    }
}

/// A release of goal money from one contribution: a withdrawal of part of it, or a reversal of all that remains,
/// which needs a reason.
public struct NativeGoalReleaseInput: Hashable, Sendable {
    public let goal: NativeGoalSource
    public let allocation: EntityID<FundingAllocation>
    public let useID: EntityID<FundingUse>
    public let operationID: UUID
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public var reason: String?
    /// The person confirmed that the release takes protected money or money below the minimum reserve.
    public var confirmed: Bool

    public init(
        goal: NativeGoalSource, allocation: EntityID<FundingAllocation>, cutoff: FinancialDate,
        timeZoneIdentifier: String
    ) {
        self.goal = goal; self.allocation = allocation; self.cutoff = cutoff
        self.timeZoneIdentifier = timeZoneIdentifier
        useID = .init(); operationID = UUID(); reason = nil; confirmed = false
    }
}

public struct NativeGoalReleasePrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let review: ReviewedGoalRelease
}

public enum NativeGoalReleasePreparation {
    /// A nil amount is a reversal: it releases all that remains of the contribution and needs a reason.
    public static func prepare(
        _ input: NativeGoalReleaseInput, amount: Money?, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeGoalReleasePrepared {
        let book = read.ledger
        guard input.goal.goal.metadata.spaceID == book.spaceID else { throw DomainValidationError.scopeMismatch }
        guard let currency = input.goal.target.definition.target?.currency,
            let allocation = book.planning.allocations.first(where: { $0.id == input.allocation }),
            allocation.target == input.goal.goal.target, allocation.metadata.state.isActive
        else { throw DomainValidationError.conflict }
        let remaining = try allocation.remaining(after: book.planning.uses.filter { $0.allocation.id == allocation.id })
        // Only a reversal keeps a reason, so a withdrawal of everything stays a withdrawal.
        let reason = amount == nil ? input.reason.flatMap { DomainText.label($0, maximumLength: 200) } : nil
        let money: Money
        if let amount {
            try amount.require(currency: currency)
            guard amount.amount <= remaining.amount else { throw DomainValidationError.outOfRange("goal release") }
            money = amount
        } else {
            guard reason != nil else { throw DomainValidationError.missingReference("goal reversal reason") }
            guard remaining.isPositive else { throw DomainValidationError.invalidState("goal contribution released") }
            money = remaining
        }
        let use = try FundingUse(
            id: input.useID, metadata: .init(spaceID: book.spaceID, createdAt: instant),
            allocation: .init(spaceID: book.spaceID, id: allocation.id), money: money,
            kind: .released(confirmedProtectedRelease: input.confirmed), reason: reason)
        let review = try ReviewedGoalRelease(
            basis: read.basis, cutoff: input.cutoff, currency: currency,
            goal: .init(spaceID: book.spaceID, id: input.goal.goal.id), use: use,
            timeZoneIdentifier: input.timeZoneIdentifier)
        let command = try LedgerCommand(
            identity: .init(operationID: input.operationID, payloadDigest: digest(review, deviceID: deviceID)),
            operations: [.reviewedGoalRelease(review)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try book.applying(command, at: instant)
        return .init(command: command, expectedBasis: read.basis, review: review)
    }

    private static func digest(_ review: ReviewedGoalRelease, deviceID: UUID) throws -> String {
        let values = [
            review.basis.spaceID.rawValue.uuidString, review.basis.principal.rawValue.uuidString,
            review.basis.storeID.uuidString, String(review.basis.storeGeneration.rawValue),
            review.goal.id.rawValue.uuidString, review.use.id.rawValue.uuidString,
            review.use.allocation.id.rawValue.uuidString, review.use.money.amount.canonicalString, review.currency.code,
            review.use.reason ?? "",
            review.use.kind == .released(confirmedProtectedRelease: true) ? "confirmed" : "open",
            "\(review.cutoff.year)-\(review.cutoff.month)-\(review.cutoff.day)",
            review.timeZoneIdentifier, deviceID.uuidString,
            String(review.use.metadata.createdAt.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
