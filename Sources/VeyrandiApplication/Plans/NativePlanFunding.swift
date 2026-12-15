public import Foundation
public import VeyrandiCore

public protocol NativeFundedPlanStore: NativeLifeBookStore {
    func saveFundedPlan(
        _ plan: NativePlan, expectedRevision: Int, funding: NativePlanFundingPrepared, at instant: Date
    ) async throws -> (book: NativeLifeBook, read: FinancialEngineRead)
}

public struct NativePlanFundingPrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public init(command: LedgerCommand, expectedBasis: CalculationReadBasis) {
        self.command = command
        self.expectedBasis = expectedBasis
    }
}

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

public enum NativePlanFundingPreparation {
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

    public static func release(
        _ plan: NativePlan, amount: Money, read: FinancialEngineRead, context: NativePlanFundingContext
    ) throws -> NativePlanFundingPrepared {
        try use(
            plan, amount: amount, kind: .released(confirmedProtectedRelease: true), read: read, context: context)
    }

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

    static func run(
        _ read: FinancialEngineRead, cutoff: FinancialDate, currency: Currency, rates: [ExchangeRateBasis] = []
    ) throws -> FundingRun {
        var records = FundingRecords()
        records.targets = read.ledger.planning.targets
        records.allocations = read.ledger.planning.allocations
        records.uses = read.ledger.planning.uses
        records.reassignments = read.ledger.planning.reassignments
        records.rates = rates
        return try FundingEngine.evaluate(
            read: read.fundingRead(cutoff: cutoff, reportingCurrency: currency, records: records),
            currentReadBasis: read.basis)
    }

    public static func heldBalances(
        _ plan: NativePlan, currency: Currency, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> [Money] {
        let owned = read.ledger.planning.allocations.filter { $0.target.id == plan.fundingTarget }
        guard !owned.isEmpty else { return [] }
        let balances = try run(read, cutoff: cutoff, currency: currency).outstanding
        var totals: [Currency: Money] = [:]
        for allocation in owned {
            guard let left = balances[allocation.id], left.isPositive else { continue }
            totals[left.currency] = try totals[left.currency]?.adding(left) ?? left
        }
        return totals.values.sorted { $0.currency.code < $1.currency.code }
    }

    public static func releaseBalances(
        _ plan: NativePlan, amounts: [Money], read: FinancialEngineRead, context: NativePlanFundingContext
    ) throws -> NativePlanFundingPrepared {
        let commands = try amounts.map { try release(plan, amount: $0, read: read, context: context).command }
        guard let first = commands.first else { throw DomainValidationError.invalidValue("plan release") }
        if commands.count == 1 { return .init(command: first, expectedBasis: read.basis) }
        let digest = try digest(["plan releases"] + commands.map { $0.identity.payloadDigest })
        let command = try LedgerCommand(
            identity: .init(payloadDigest: digest), operations: commands.flatMap(\.operations),
            authorDeviceID: context.deviceID, detailedHistory: true)
        _ = try read.ledger.applying(command, at: context.instant)
        return .init(command: command, expectedBasis: read.basis)
    }

    public static func held(
        _ plan: NativePlan, currency: Currency, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> Money {
        let items = try allocations(plan, currency: currency, read: read, cutoff: cutoff)
        return try items.reduce(Money(.zero, currency: currency)) { try $0.adding($1.left) }
    }

    private static func allocations(
        _ plan: NativePlan, currency: Currency, read: FinancialEngineRead, cutoff: FinancialDate
    ) throws -> [(allocation: FundingAllocation, left: Money)] {
        let owned = read.ledger.planning.allocations.filter {
            $0.metadata.state.hasFinancialEffect && $0.target.id == plan.fundingTarget
                && $0.assignment.money.currency == currency
        }
        guard !owned.isEmpty else { return [] }
        let balances = try run(read, cutoff: cutoff, currency: currency).outstanding
        var result: [(allocation: FundingAllocation, left: Money)] = []
        for allocation in owned {
            guard let left = balances[allocation.id] else { throw DomainValidationError.conflict }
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
        for item in try allocations(plan, currency: amount.currency, read: read, cutoff: cutoff) {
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
        try CommandFingerprint.digest(values)
    }
}

public enum NativePlanRecords {
    public struct Link: Hashable, Sendable {
        public let plan: NativePlan
        public let command: LedgerCommand?
    }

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
        guard request.event.dates.financialDate <= context.cutoff else { throw DomainValidationError.conflict }
        let next = try planWithLink(request, plan: plan, plans: plans, read: read, instant: context.instant)
        let command =
            request.role == .payment
            ? try NativePlanFundingPreparation.consume(
                plan, amount: request.amount, component: next.payments[next.payments.count - 1].component, read: read,
                context: context)
            : nil
        return .init(plan: next, command: command)
    }

    static func planWithLink(
        _ request: Request, plan: NativePlan, plans: [NativePlan], read: FinancialEngineRead, instant: Date
    ) throws -> NativePlan {
        let (event, amount, stage, role) = (request.event, request.amount, request.stage, request.role)
        guard read.ledger.events.contains(event), event.metadata.state.isActive else {
            throw DomainValidationError.conflict
        }
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        if let stage = plan.stages.first(where: { $0.id == stage }) {
            try amount.require(currency: stage.amount.currency)
        }
        if role != .payment {
            guard let stage else { throw DomainValidationError.missingReference("deposit outcome stage") }
            guard plan.stages.first(where: { $0.id == stage })?.refundable == true else {
                throw DomainValidationError.invalidValue("deposit outcome stage")
            }
        }
        guard let part = component(in: event, plan: plan, stage: stage, role: role) else {
            throw DomainValidationError.invalidValue("plan payment component")
        }
        try amount.require(currency: part.amount.currency)
        let left = try remaining(
            for: part, event: event, plan: plan, plans: plans, stage: stage, role: role, book: read.ledger)
        guard amount.amount <= left.amount else { throw DomainValidationError.outOfRange("plan actual allocation") }
        var next = plan
        next.payments.append(
            .init(event: event.id, component: part.id, amount: amount, stage: stage, role: role))
        next.updatedAt = max(instant, plan.createdAt)
        try NativePlanRules.validate(next)
        return next
    }
}
