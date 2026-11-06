import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeCashBudgetProposalLine: Hashable, Sendable, Identifiable {
    public let source: NativeCashBudgetSource
    public let period: BudgetPeriod
    public let allocationID: EntityID<FundingAllocation>
    public let requested: Money
    public var id: EntityID<Budget> { source.plan.budget.id }
    public init(
        source: NativeCashBudgetSource, period: BudgetPeriod, allocationID: EntityID<FundingAllocation>,
        requested: Money
    ) {
        self.source = source; self.period = period; self.allocationID = allocationID; self.requested = requested
    }
}

/// A local proposal for selected envelopes. Preview changes nothing; one confirmation writes all amounts.
public struct NativeCashBudgetProposalInput: Hashable, Sendable {
    public let spaceID: SpaceID
    public let currency: Currency
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public let operationID: UUID
    public let lines: [NativeCashBudgetProposalLine]
    public var selected: Set<EntityID<Budget>> = []
    public var allowPartial = false

    public init(
        currency: Currency, read: FinancialEngineRead, cutoff: FinancialDate, timeZoneIdentifier: String
    ) throws {
        let run = try NativeCashBudgetFunding.run(currency: currency, read: read, cutoff: cutoff)
        spaceID = read.ledger.spaceID; self.currency = currency; self.cutoff = cutoff
        self.timeZoneIdentifier = timeZoneIdentifier; operationID = UUID()
        lines = try NativeCashBudgetFunding.sources(in: read.ledger, currency: currency).compactMap { source in
            guard
                let period = source.plan.periods.first(where: {
                    $0.metadata.state.isActive && $0.definition.dates.contains(cutoff)
                }),
                let requested = try NativeCashBudgetFunding.request(source, period: period, run: run)
            else { return nil }
            return .init(source: source, period: period, allocationID: .init(), requested: requested)
        }
    }

    public init(
        restoringOperationID operationID: UUID, spaceID: SpaceID, currency: Currency, cutoff: FinancialDate,
        timeZoneIdentifier: String, lines: [NativeCashBudgetProposalLine], selected: Set<EntityID<Budget>>,
        allowPartial: Bool
    ) throws {
        for line in lines {
            try line.source.plan.budget.metadata.require(spaceID: spaceID)
            guard line.source.plan.periods.contains(line.period), line.requested.currency == currency else {
                throw DomainValidationError.conflict
            }
        }
        guard selected.isSubset(of: Set(lines.map(\.id))) else { throw DomainValidationError.conflict }
        self.operationID = operationID; self.spaceID = spaceID; self.currency = currency; self.cutoff = cutoff
        self.timeZoneIdentifier = timeZoneIdentifier; self.lines = lines; self.selected = selected
        self.allowPartial = allowPartial
    }

    public func startingFreshReview(read: FinancialEngineRead) throws -> Self {
        var fresh = try Self(
            currency: currency, read: read, cutoff: cutoff, timeZoneIdentifier: timeZoneIdentifier)
        fresh.selected = selected.intersection(fresh.lines.map(\.id)); fresh.allowPartial = allowPartial
        return fresh
    }
}

public struct NativeCashBudgetProposalRow: Hashable, Sendable, Identifiable {
    public let line: NativeCashBudgetProposalLine
    public let suggested: Money
    public let shortage: Money
    public var id: EntityID<Budget> { line.id }
}

public struct NativeCashBudgetProposalPrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let review: ReviewedFundingProposal
}

public enum NativeCashBudgetProposalPreparation {
    /// Rows follow the funding order: higher priority, then explicit order, then stable identity.
    public static func preview(
        _ input: NativeCashBudgetProposalInput, read: FinancialEngineRead
    ) throws -> [NativeCashBudgetProposalRow] {
        guard input.spaceID == read.ledger.spaceID else { throw DomainValidationError.scopeMismatch }
        let run = try NativeCashBudgetFunding.run(currency: input.currency, read: read, cutoff: input.cutoff)
        let selected = input.lines.filter { input.selected.contains($0.id) }
        for line in selected {
            guard read.ledger.planning.budgets.contains(line.source.plan),
                read.ledger.planning.targets.contains(line.source.target),
                try NativeCashBudgetFunding.request(line.source, period: line.period, run: run) == line.requested
            else { throw DomainValidationError.conflict }
        }
        let requests = try selected.enumerated().map { index, line in
            try FundingRequest(
                target: .init(spaceID: input.spaceID, id: line.source.target.id), money: line.requested,
                allowPartial: input.allowPartial, order: index)
        }
        let plan = try FundingEngine.propose(run: run, requests: requests, currentReadBasis: read.basis)
        return try plan.proposals.map { proposal in
            guard let line = selected.first(where: { $0.source.target.id == proposal.request.target.id }) else {
                throw DomainValidationError.missingReference("funding proposal line")
            }
            return .init(line: line, suggested: proposal.suggested, shortage: proposal.shortage)
        }
    }

    public static func prepare(
        _ input: NativeCashBudgetProposalInput, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeCashBudgetProposalPrepared {
        let rows = try preview(input, read: read)
        let requests = rows.filter(\.suggested.isPositive)
        guard !requests.isEmpty else { throw DomainValidationError.outOfRange("funding shortage") }
        let targets = Dictionary(uniqueKeysWithValues: read.ledger.planning.targets.map { ($0.id, $0) })
        let allocations = try requests.map { row -> FundingAllocation in
            let target = targets[row.line.source.target.id]
            return try FundingAllocation(
                id: row.line.allocationID, metadata: .init(spaceID: input.spaceID, createdAt: instant),
                target: .init(spaceID: input.spaceID, id: row.line.source.target.id),
                assignment: .init(
                    money: row.suggested, source: .pool, protected: target?.definition.purpose == .protectedReserve),
                period: row.line.period.definition.dates)
        }
        let review = try ReviewedFundingProposal(
            basis: read.basis, cutoff: input.cutoff, currency: input.currency, allocations: allocations,
            timeZoneIdentifier: input.timeZoneIdentifier)
        let command = try LedgerCommand(
            identity: .init(operationID: input.operationID, payloadDigest: digest(review, deviceID: deviceID)),
            operations: [.reviewedFundingProposal(review)], authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(command: command, expectedBasis: read.basis, review: review)
    }

    private static func digest(_ review: ReviewedFundingProposal, deviceID: UUID) throws -> String {
        var values = [
            review.basis.spaceID.rawValue.uuidString, review.basis.principal.rawValue.uuidString,
            review.basis.storeID.uuidString, String(review.basis.storeGeneration.rawValue),
            String(review.basis.accessRevision.generation.rawValue), review.currency.code,
            "\(review.cutoff.year)-\(review.cutoff.month)-\(review.cutoff.day)", review.timeZoneIdentifier,
            deviceID.uuidString,
        ]
        for allocation in review.allocations {
            values += [
                allocation.id.rawValue.uuidString, allocation.target.id.rawValue.uuidString,
                allocation.assignment.money.amount.canonicalString, String(allocation.assignment.protected),
                String(allocation.metadata.createdAt.timeIntervalSinceReferenceDate),
            ]
        }
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
