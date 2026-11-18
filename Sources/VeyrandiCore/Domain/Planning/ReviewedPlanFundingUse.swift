import Foundation

/// A standalone immutable review releases money held for a plan or links it to one accepted actual.
public struct ReviewedPlanFundingUse: Hashable, Sendable {
    public let basis: CalculationReadBasis
    public let cutoff: FinancialDate
    public let currency: Currency
    public let use: FundingUse
    public let timeZoneIdentifier: String

    public init(
        basis: CalculationReadBasis, cutoff: FinancialDate, currency: Currency, use: FundingUse,
        timeZoneIdentifier: String
    ) throws {
        try use.metadata.require(spaceID: basis.spaceID)
        try use.money.require(currency: currency)
        if case .reassigned = use.kind {
            throw DomainValidationError.invalidValue("funding use requires destination review")
        }
        guard let zone = DomainTimeZone.zone(for: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("funding financial timezone")
        }
        self.basis = basis; self.cutoff = cutoff; self.currency = currency; self.use = use
        self.timeZoneIdentifier = zone.identifier
    }

    func requireCurrentDay(at instant: Date) throws {
        guard let today = try DomainTimeZone.day(of: instant, in: timeZoneIdentifier) else {
            throw DomainValidationError.invalidValue("funding financial timezone")
        }
        guard today == cutoff else { throw DomainValidationError.conflict }
    }
}

extension LedgerCommandWorkingRead {
    /// Uses accepted earlier in the command count, so one command can draw on several allocations of a plan.
    mutating func acceptPlanFundingUse(_ review: ReviewedPlanFundingUse, at instant: Date) throws {
        try review.requireCurrentDay(at: instant)
        guard review.basis.storeGeneration == sourceBook.generation else { throw DomainValidationError.conflict }
        guard !uses.contains(where: { $0.id == review.use.id }) else {
            throw DomainValidationError.invalidState("funding use is immutable")
        }
        try sourceBook.requirePlanFundingUse(review)
        let value = review.use
        let use = try FundingUse(
            id: value.id, metadata: rebasedMetadata(value.metadata, previous: nil, at: instant),
            allocation: value.allocation, money: value.money, kind: value.kind, reason: value.reason)
        var records = FundingRecords()
        records.targets = sourceBook.planning.targets; records.allocations = sourceBook.planning.allocations
        records.uses = uses
        let captured = try FinancialEngineRead(ledger: sourceBook, basis: review.basis).fundingRead(
            cutoff: review.cutoff, reportingCurrency: review.currency, records: records)
        let run = try FundingEngine.evaluate(read: captured, currentReadBasis: review.basis)
        var mutation = FundingMutation(); mutation.uses = [use]
        let accepted = try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: review.basis)
        guard accepted.basis.storeGeneration == (try sourceBook.generation.advanced()) else {
            throw DomainValidationError.conflict
        }
        uses = accepted.records.uses
    }
}

extension LedgerBook {
    func requirePlanFundingUse(_ review: ReviewedPlanFundingUse) throws {
        guard let allocation = planning.allocations.first(where: { $0.id == review.use.allocation.id }),
            allocation.metadata.state.isActive,
            let target = planning.targets.first(where: { $0.id == allocation.target.id }),
            target.metadata.state.isActive, target.definition.purpose == .plan
        else { throw DomainValidationError.conflict }
        try review.use.money.require(currency: allocation.assignment.money.currency)
        guard case .consumed(let actual) = review.use.kind else { return }
        guard let event = events.first(where: { $0.components.contains { $0.id == actual.id } }),
            event.metadata.state.isActive, event.dates.financialDate <= review.cutoff,
            let part = event.components.first(where: { $0.id == actual.id }), part.metadata.state.isActive,
            [.expense, .fee, .interest].contains(part.purpose)
        else { throw DomainValidationError.invalidState("plan funding actual") }
        try part.amount.require(currency: review.use.money.currency)
        guard review.use.money.amount <= part.amount.amount else {
            throw DomainValidationError.outOfRange("plan funding actual")
        }
    }
}
