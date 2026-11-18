import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativePlanFundingPrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public init(command: LedgerCommand, expectedBasis: CalculationReadBasis) {
        self.command = command
        self.expectedBasis = expectedBasis
    }
}

/// The read day, time zone, device and instant that one plan funding command is prepared for.
public struct NativePlanFundingContext: Hashable, Sendable {
    public let cutoff: FinancialDate
    public let timeZoneIdentifier: String
    public let deviceID: UUID
    public let instant: Date

    public init(cutoff: FinancialDate, timeZoneIdentifier: String, deviceID: UUID, at instant: Date) {
        self.cutoff = cutoff
        self.timeZoneIdentifier = timeZoneIdentifier
        self.deviceID = deviceID
        self.instant = instant
    }
}

/// Assigning money to a plan reserves received cash through the ledger. Nothing here moves money.
public enum NativePlanFundingPreparation {
    /// The command that creates the funding owner of the plan, or nil when the ledger already has it.
    public static func owner(
        _ plan: NativePlan, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> LedgerCommand? {
        let space = read.ledger.spaceID
        if read.ledger.planning.targets.contains(where: { $0.id == plan.fundingTarget }) { return nil }
        let target = try FundingTarget(
            id: plan.fundingTarget, metadata: .init(spaceID: space, createdAt: instant), name: plan.name,
            definition: .init(purpose: .plan))
        let digest = try digest(["plan owner", space.rawValue.uuidString, target.id.rawValue.uuidString])
        return try LedgerCommand(
            identity: .init(payloadDigest: digest), operations: [.fundingTarget(target)], authorDeviceID: deviceID,
            detailedHistory: true)
    }

    public static func assign(
        _ plan: NativePlan, amount: Money, source: FundingSource, read: FinancialEngineRead,
        context: NativePlanFundingContext
    ) throws -> NativePlanFundingPrepared {
        let (cutoff, timeZoneIdentifier, deviceID, instant) = (
            context.cutoff, context.timeZoneIdentifier, context.deviceID, context.instant
        )
        let space = read.ledger.spaceID
        guard let target = read.ledger.planning.targets.first(where: { $0.id == plan.fundingTarget }),
            target.metadata.state.isActive
        else { throw DomainValidationError.conflict }
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        try NativeGoalAssignmentPreparation.requireSource(source, currency: amount.currency, book: read.ledger)
        let allocation = try FundingAllocation(
            metadata: .init(spaceID: space, createdAt: instant), target: .init(spaceID: space, id: target.id),
            assignment: .init(money: amount, source: source))
        let review = try ReceivedCashAssignment(
            basis: read.basis, cutoff: cutoff, currency: amount.currency, allocation: allocation,
            timeZoneIdentifier: timeZoneIdentifier)
        let digest = try digest([
            "plan assign", space.rawValue.uuidString, String(read.basis.storeGeneration.rawValue),
            allocation.id.rawValue.uuidString, target.id.rawValue.uuidString, amount.amount.canonicalString,
            amount.currency.code, deviceID.uuidString,
        ])
        let command = try LedgerCommand(
            identity: .init(payloadDigest: digest), operations: [.receivedCashAssignment(review)],
            authorDeviceID: deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(command: command, expectedBasis: read.basis)
    }

    /// Returns held money to the pool, newest assignment first, in the currency of the assignments.
    public static func release(
        _ plan: NativePlan, amount: Money, read: FinancialEngineRead, context: NativePlanFundingContext
    ) throws -> NativePlanFundingPrepared {
        try use(
            plan, amount: amount, kind: .released(confirmedProtectedRelease: true), read: read, context: context)
    }

    /// Consumes held money for one linked record, up to what the plan holds. Nil when the plan holds no money.
    static func consume(
        _ plan: NativePlan, amount: Money, component: EntityID<EventComponent>, read: FinancialEngineRead,
        context: NativePlanFundingContext
    ) throws -> LedgerCommand? {
        let held = try held(plan, currency: amount.currency, read: read, cutoff: context.cutoff)
        guard !held.amount.isZero else { return nil }
        let money = amount.amount < held.amount ? amount : held
        let reference = ScopedReference<EventComponent>(spaceID: read.ledger.spaceID, id: component)
        return try use(
            plan, amount: money, kind: .consumed(reference), read: read, context: context
        ).command
    }

    /// The money the plan holds now in one currency.
    public static func held(
        _ plan: NativePlan, currency: Currency, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> Money {
        try allocations(plan, currency: currency, read: read).reduce(Money(.zero, currency: currency)) {
            try $0.adding($1.left)
        }
    }

    private static func allocations(
        _ plan: NativePlan, currency: Currency, read: FinancialEngineRead
    ) throws -> [(allocation: FundingAllocation, left: Money)] {
        let owned = read.ledger.planning.allocations.filter {
            $0.target.id == plan.fundingTarget && $0.assignment.money.currency == currency
        }
        var result: [(allocation: FundingAllocation, left: Money)] = []
        for allocation in owned {
            let uses = read.ledger.planning.uses.filter { $0.allocation.id == allocation.id }
            let left = try allocation.remaining(after: uses)
            if !left.amount.isZero { result.append((allocation, left)) }
        }
        return result.sorted { $0.allocation.metadata.createdAt > $1.allocation.metadata.createdAt }
    }

    private static func use(
        _ plan: NativePlan, amount: Money, kind: FundingUseKind, read: FinancialEngineRead,
        context: NativePlanFundingContext
    ) throws -> NativePlanFundingPrepared {
        let (cutoff, timeZoneIdentifier, deviceID, instant) = (
            context.cutoff, context.timeZoneIdentifier, context.deviceID, context.instant
        )
        let label: String
        if case .consumed = kind { label = "plan use" } else { label = "plan release" }
        try amount.requirePositive()
        let space = read.ledger.spaceID
        var rest = amount
        var operations: [LedgerCommandOperation] = []
        var parts = [
            label, space.rawValue.uuidString, String(read.basis.storeGeneration.rawValue), deviceID.uuidString,
        ]
        for item in try allocations(plan, currency: amount.currency, read: read) {
            guard !rest.amount.isZero else { break }
            let money = rest.amount < item.left.amount ? rest : item.left
            let use = try FundingUse(
                metadata: .init(spaceID: space, createdAt: instant),
                allocation: .init(spaceID: space, id: item.allocation.id), money: money, kind: kind)
            operations.append(
                .reviewedPlanFundingUse(
                    try .init(
                        basis: read.basis, cutoff: cutoff, currency: amount.currency, use: use,
                        timeZoneIdentifier: timeZoneIdentifier)))
            parts += [use.id.rawValue.uuidString, money.amount.canonicalString]
            rest = try rest.subtracting(money)
        }
        guard rest.amount.isZero else { throw DomainValidationError.outOfRange("plan funding held") }
        let command = try LedgerCommand(
            identity: .init(payloadDigest: digest(parts)), operations: operations, authorDeviceID: deviceID,
            detailedHistory: true)
        _ = try read.ledger.applying(command, at: instant)
        return .init(command: command, expectedBasis: read.basis)
    }

    private static func digest(_ values: [String]) throws -> String {
        SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}

/// Links confirmed records to a plan. The link states a share; the record stays the only owner of the money.
public enum NativePlanRecords {
    public struct Link: Hashable, Sendable {
        public let plan: NativePlan
        /// The ledger command that consumes held money for a payment, when the plan holds any.
        public let command: LedgerCommand?
    }

    /// The records that a plan can link: for a payment, the confirmed expenses with an unlinked share; for a
    /// deposit outcome, the confirmed records of the space.
    public static func candidates(
        plan: NativePlan, book: NativeLifeBook, read: LedgerBook, role: NativePlanPaymentRole, today: FinancialDate
    ) -> [NativeWaitCandidate] {
        let candidates = read.events.compactMap { NativeWishlist.confirmed($0.id, read: read, today: today) }
            .sorted { ($0.day, $0.event.rawValue.uuidString) > ($1.day, $1.event.rawValue.uuidString) }
        guard role == .payment else { return Array(candidates.prefix(50)) }
        let links = book.plans.flatMap(\.payments).filter { $0.role == .payment }
        return Array(
            candidates.filter { candidate in
                guard
                    let taken = try? links.filter({ $0.event == candidate.event })
                        .reduce(Money(.zero, currency: candidate.amount.currency), { try $0.adding($1.amount) })
                else { return false }
                return taken.amount < candidate.amount.amount
            }
            .prefix(50))
    }

    /// The record and the share that one plan link names.
    public struct Request: Hashable, Sendable {
        public let event: LedgerEvent
        public let amount: Money
        public let stage: EntityID<PaymentStage>?
        public let role: NativePlanPaymentRole

        public init(
            _ event: LedgerEvent, amount: Money, stage: EntityID<PaymentStage>?, role: NativePlanPaymentRole
        ) {
            self.event = event
            self.amount = amount
            self.stage = stage
            self.role = role
        }
    }

    public static func link(
        _ request: Request, plan: NativePlan, plans: [NativePlan], read: FinancialEngineRead,
        context: NativePlanFundingContext
    ) throws -> Link {
        let next = try planWithLink(request, plan: plan, plans: plans, read: read, instant: context.instant)
        let command =
            request.role == .payment
            ? try NativePlanFundingPreparation.consume(
                plan, amount: request.amount, component: next.payments[next.payments.count - 1].component, read: read,
                context: context)
            : nil
        return .init(plan: next, command: command)
    }

    /// Checks one link against the record and the other links, and returns the plan with that link.
    static func planWithLink(
        _ request: Request, plan: NativePlan, plans: [NativePlan], read: FinancialEngineRead, instant: Date
    ) throws -> NativePlan {
        let (event, amount, stage, role) = (request.event, request.amount, request.stage, request.role)
        guard read.ledger.events.contains(event), event.metadata.state.isActive,
            // The share is of the expense that the candidate list shows, also when a fee comes first.
            let active = Optional(event.components.filter { $0.metadata.state.isActive }),
            let part = active.first(where: { $0.purpose == .expense && $0.amount.isPositive }) ?? active.first
        else { throw DomainValidationError.conflict }
        try amount.requirePositive()
        try amount.require(currency: part.amount.currency)
        var next = plan
        if role == .payment {
            let taken = plans.flatMap(\.payments).filter { $0.role == .payment && $0.component == part.id }
            let total = try taken.reduce(amount) { try $0.adding($1.amount) }
            guard total.amount <= part.amount.amount else {
                throw DomainValidationError.outOfRange("plan actual allocation")
            }
        } else if let stage {
            // A deposit outcome names the same deposit stage, and the exposure must keep fitting what was paid.
            guard plan.stages.first(where: { $0.id == stage })?.refundable == true else {
                throw DomainValidationError.invalidValue("deposit outcome stage")
            }
            let links = plan.payments.filter { $0.stage == stage }
            let paid = try links.filter { $0.role == .payment }.reduce(Money(.zero, currency: amount.currency)) {
                try $0.adding($1.amount)
            }
            let settled = try links.filter { $0.role != .payment }.reduce(amount) { try $0.adding($1.amount) }
            guard settled.amount <= paid.amount else { throw DomainValidationError.outOfRange("deposit exposure") }
        } else {
            throw DomainValidationError.missingReference("deposit outcome stage")
        }
        next.payments.append(
            .init(event: event.id, component: part.id, amount: amount, stage: stage, role: role))
        next.updatedAt = max(instant, plan.createdAt)
        try NativeLifeRules.validate(next)
        return next
    }
}
