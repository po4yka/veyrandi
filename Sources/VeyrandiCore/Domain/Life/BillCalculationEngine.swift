import Foundation

extension LifeCalculationEngine {
    public static func bill(
        _ read: BillCalculationRead, currentReadBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<BillSummary> {
        try read.source.context.requireCurrent(currentReadBasis)
        try BillCalculationValidation.validate(read)
        var state = BillCalculationState(read: read)
        for settlement in read.settlements { try state.include(settlement) }
        return try state.result()
    }

    /// Validates several bills together. Effective shares that link one receivable Debt must not exceed its principal.
    /// Received settlements must not over-claim one repayment component.
    public static func validateBillPortfolio(
        _ reads: [BillCalculationRead], currentReadBasis: CalculationReadBasis
    ) throws {
        try PlanningValidation.unique(reads.map(\.bill.id))
        var coverage = BillReceivableCoverage()
        var claims: [ScopedReference<EventComponent>: ExactRational] = [:]
        for read in reads {
            try read.source.context.requireCurrent(currentReadBasis)
            try BillCalculationValidation.validate(read, coverage: &coverage)
            var state = BillCalculationState(read: read)
            for settlement in read.settlements { try state.include(settlement) }
            for (reference, claim) in state.actualClaims {
                let total = try (claims[reference] ?? .zero).adding(claim.native)
                guard try ActualClaimCap.isWithin(total, limit: claim.limit) else {
                    throw DomainValidationError.outOfRange("bill actual coverage")
                }
                claims[reference] = total
            }
        }
    }
}

/// Running total of effective share amounts per receivable Debt.
struct BillReceivableCoverage {
    private var totals: [ScopedReference<Debt>: Money] = [:]

    mutating func add(_ share: BillShare, debt: Debt, reference: ScopedReference<Debt>) throws {
        let total = try (totals[reference] ?? Money(.zero, currency: share.amount.currency)).adding(share.amount)
        guard total.amount <= debt.definition.principal.amount else {
            throw DomainValidationError.outOfRange("bill receivable coverage")
        }
        totals[reference] = total
    }
}

enum BillCalculationValidation {
    static func validate(_ read: BillCalculationRead) throws {
        var coverage = BillReceivableCoverage()
        try validate(read, coverage: &coverage)
    }

    static func validate(_ read: BillCalculationRead, coverage: inout BillReceivableCoverage) throws {
        let space = read.source.context.basis.spaceID
        try read.bill.metadata.require(spaceID: space)
        guard read.bill.metadata.state.hasFinancialEffect else {
            throw DomainValidationError.invalidState("inactive bill")
        }
        try PlanningValidation.unique(read.participants.map(\.id))
        try PlanningValidation.unique(read.settlements.map(\.id))
        guard read.settlements.count <= 100000 else { throw DomainValidationError.outOfRange("bill settlements") }
        try PlanningValidation.unique(read.shares.map(\.id))
        try PlanningValidation.unique(read.debts.map(\.id))
        for share in read.shares { try share.metadata.require(spaceID: space) }
        for debt in read.debts { try debt.metadata.require(spaceID: space) }
        _ = try read.bill.reconciledShares(read.shares)
        try validateParticipants(read)
        try validateReceivables(read, coverage: &coverage)
        let actual = try read.source.component(read.bill.actual, includeFuture: true)
        guard actual.component.purpose == .expense,
            actual.movements.allSatisfy({ $0.amount.isNegative }), actual.component.amount == read.bill.total
        else { throw DomainValidationError.invalidValue("bill actual cost") }
    }

    private static func validateParticipants(_ read: BillCalculationRead) throws {
        let space = read.source.context.basis.spaceID
        for participant in read.participants {
            try participant.metadata.require(spaceID: space)
            guard participant.metadata.state.hasFinancialEffect else { continue }
            if let ref = participant.counterparty {
                guard
                    read.source.ledger.catalog.counterparties.contains(where: {
                        $0.id == ref.id && $0.metadata.state.hasFinancialEffect
                    })
                else { throw DomainValidationError.missingReference("bill counterparty") }
            }
            guard participant.bill.id == read.bill.id else {
                throw DomainValidationError.missingReference("participant bill")
            }
        }
    }

    private static func validateReceivables(
        _ read: BillCalculationRead, coverage: inout BillReceivableCoverage
    ) throws {
        for share in read.shares where share.metadata.state.hasFinancialEffect {
            if let ref = share.definition.receivable {
                guard let debt = read.debts.first(where: { $0.id == ref.id && $0.metadata.state.hasFinancialEffect })
                else { throw DomainValidationError.missingReference("bill receivable") }
                guard debt.definition.direction == .receivable,
                    debt.definition.principal.currency == share.amount.currency
                else { throw DomainValidationError.invalidValue("bill receivable principal") }
                try coverage.add(share, debt: debt, reference: ref)
            }
            guard
                read.participants.contains(where: {
                    $0.id == share.participant.id && $0.metadata.state.hasFinancialEffect
                })
            else { throw DomainValidationError.missingReference("bill participant") }
        }
    }

}

/// The exact native claims on one repayment actual and the limit they share.
struct BillActualClaim {
    let native: ExactRational
    let limit: Money
}

struct BillCalculationState {
    let read: BillCalculationRead
    var received: [EntityID<BillShare>: Money] = [:]
    var forgiven: [EntityID<BillShare>: Money] = [:]
    var disputed: [EntityID<BillShare>: Money] = [:]
    var actualClaims: [ScopedReference<EventComponent>: BillActualClaim] = [:]
    var shareClaims: [EntityID<BillShare>: Money] = [:]

    mutating func include(_ settlement: BillSettlement) throws {
        try settlement.metadata.require(spaceID: read.source.context.basis.spaceID)
        guard settlement.metadata.state.hasFinancialEffect else { return }
        guard
            let share = read.shares.first(where: {
                $0.id == settlement.share.id && $0.metadata.state.hasFinancialEffect
            }),
            !share.definition.personal, settlement.amount.currency == share.amount.currency
        else { throw DomainValidationError.invalidValue("bill settlement share") }
        switch settlement.kind {
        case .received(let ref):
            try claimActual(settlement, reference: ref, share: share)
            try claim(settlement.amount, share: share)
            guard settlement.date <= read.source.context.cutoff else { return }
            received[share.id] = try (received[share.id] ?? Money(.zero, currency: share.amount.currency)).adding(
                settlement.amount)
        case .forgiven:
            try claim(settlement.amount, share: share)
            guard settlement.date <= read.source.context.cutoff else { return }
            forgiven[share.id] = try (forgiven[share.id] ?? Money(.zero, currency: share.amount.currency)).adding(
                settlement.amount)
        case .disputed:
            guard settlement.date <= read.source.context.cutoff else { return }
            disputed[share.id] = try (disputed[share.id] ?? Money(.zero, currency: share.amount.currency)).adding(
                settlement.amount)
        }
    }

    private mutating func claimActual(
        _ settlement: BillSettlement, reference ref: ScopedReference<EventComponent>, share: BillShare
    ) throws {
        let actual = try read.source.component(ref, includeFuture: true)
        guard actual.component.purpose == .debtPrincipal, actual.event.dates.financialDate == settlement.date,
            ref != read.bill.actual
        else { throw DomainValidationError.invalidValue("bill repayment actual") }
        let linkedAccount = share.definition.receivable.flatMap { receivable in
            read.debts.first { $0.id == receivable.id }?.definition.liabilityAccount
        }
        let limit = try DebtCalculationValidation.actualLimit(
            component: actual.component, movements: actual.movements, direction: .receivable,
            linkedAccount: linkedAccount)
        let accepted = try FinancialCalculationContext(
            basis: read.source.context.basis, cutoff: actual.event.dates.financialDate,
            reportingCurrency: actual.component.amount.currency, rates: actual.event.content.conversionRates)
        guard let amount = try accepted.converted(settlement.amount) else {
            throw DomainValidationError.missingReference("accepted conversion basis")
        }
        let native = try (actualClaims[ref]?.native ?? .zero).adding(amount.value)
        guard try ActualClaimCap.isWithin(native, limit: limit) else {
            throw DomainValidationError.outOfRange("bill actual coverage")
        }
        actualClaims[ref] = .init(native: native, limit: limit)
    }

    private mutating func claim(_ amount: Money, share: BillShare) throws {
        let total = try (shareClaims[share.id] ?? Money(.zero, currency: share.amount.currency)).adding(amount)
        guard total.amount <= share.amount.amount else {
            throw DomainValidationError.outOfRange("bill share settlement")
        }
        shareClaims[share.id] = total
    }

    func result() throws -> FinancialCalculationResult<BillSummary> {
        let context = try capturedContext()
        let actual = try read.source.component(read.bill.actual, includeFuture: true)
        guard actual.event.dates.financialDate <= context.cutoff else {
            return try .init(context: context, formula: "split-bill", value: nil, gaps: ["bill-future-actual"])
        }
        var rows: [BillParticipantSummary] = []
        var personal = ExactQuantity(value: .zero, unit: .money(context.reportingCurrency))
        var receivable = personal
        var receivedTotal = personal
        var forgivenTotal = personal
        let shares = read.shares.filter { $0.metadata.state.hasFinancialEffect }.sorted {
            ($0.participant.id.rawValue.uuidString, $0.id.rawValue.uuidString)
                < ($1.participant.id.rawValue.uuidString, $1.id.rawValue.uuidString)
        }
        for share in shares {
            guard let row = try summary(share, context: context) else {
                return try .init(
                    context: context, formula: "split-bill", value: nil,
                    gaps: ["bill-rate:\(share.amount.currency.code)"])
            }
            rows.append(row)
            if row.personal {
                personal = try personal.adding(row.original)
            } else {
                receivable = try receivable.adding(row.outstanding)
                receivedTotal = try receivedTotal.adding(row.received)
                forgivenTotal = try forgivenTotal.adding(row.forgiven)
            }
        }
        return try .init(
            context: context, formula: "split-bill",
            value: .init(
                read: read, personalCost: personal, receivable: receivable, receivedTotal: receivedTotal,
                forgivenTotal: forgivenTotal, participants: rows))
    }

    private func summary(_ share: BillShare, context: FinancialCalculationContext) throws -> BillParticipantSummary? {
        let zero = Money(.zero, currency: share.amount.currency)
        let paid = received[share.id] ?? zero
        let waived = forgiven[share.id] ?? zero
        let dispute = disputed[share.id] ?? zero
        let remaining = try share.amount.subtracting(paid).subtracting(waived)
        guard !remaining.isNegative else { throw DomainValidationError.outOfRange("bill share settlement") }
        guard dispute.amount <= share.amount.amount else {
            throw DomainValidationError.outOfRange("bill share dispute")
        }
        let contested = dispute.amount <= remaining.amount ? dispute : remaining
        guard let original = try context.converted(share.amount), let received = try context.converted(paid),
            let forgiven = try context.converted(waived), let outstanding = try context.converted(remaining),
            let disputed = try context.converted(contested)
        else { return nil }
        return .init(
            participant: share.participant, personal: share.definition.personal, original: original,
            received: received, forgiven: forgiven, outstanding: outstanding, disputed: disputed)
    }

    private func capturedContext() throws -> FinancialCalculationContext {
        let space = read.source.context.basis.spaceID
        let records =
            try [FinancialInputCapture.record(.init(spaceID: space, id: read.bill.id), metadata: read.bill.metadata)]
            + read.shares.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
            + read.participants.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
            + read.settlements.map {
                try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
            }
        let debts = try read.debts.map {
            try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata)
        }
        let counterparties = try read.source.ledger.catalog.counterparties.filter { party in
            read.participants.contains { $0.metadata.state.hasFinancialEffect && $0.counterparty?.id == party.id }
        }.map { try FinancialInputCapture.record(.init(spaceID: space, id: $0.id), metadata: $0.metadata) }
        return try read.source.context.capturing(records + debts + counterparties)
    }
}
