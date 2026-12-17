import Foundation

public struct FundingReassignment: Hashable, Sendable {
    public let use: EntityID<FundingUse>
    public let destination: EntityID<FundingAllocation>

    public init(use: EntityID<FundingUse>, destination: EntityID<FundingAllocation>) {
        self.use = use
        self.destination = destination
    }
}

public struct FundingMutation: Hashable, Sendable {
    public var allocations: [FundingAllocation] = []
    public var uses: [FundingUse] = []
    public var consumptionRates: [EntityID<FundingUse>: ExchangeRateBasis] = [:]
    public var consumptionQuantization: [EntityID<FundingUse>: DecimalQuantization] = [:]
    public var reassignments: [FundingReassignment] = []
    public var confirmedReserveReductions: Set<ScopedReference<FundingTarget>> = []

    public init() {}

    var isConfirmedRelease: Bool {
        allocations.isEmpty && reassignments.isEmpty
            && uses.allSatisfy {
                if case .released(let confirmed) = $0.kind { return confirmed }
                return false
            }
    }

    func onlyLacksRatesOfOtherCurrencies(_ run: FundingRun) -> Bool {
        guard !allocations.isEmpty, uses.isEmpty, reassignments.isEmpty,
            run.uncountedCover.values.allSatisfy({ !$0.isNegative })
        else { return false }
        let currencies = Set(allocations.map(\.assignment.money.currency))
        return run.gaps.allSatisfy {
            guard case .conversion(let pair) = $0 else { return false }
            return !currencies.contains(pair.source)
        }
    }
}

extension FundingEngine {
    public static func accept(
        run: FundingRun, mutation: FundingMutation, currentReadBasis: CalculationReadBasis
    ) throws -> FundingRead {
        try run.requireCurrent(currentReadBasis)
        guard run.isComplete || mutation.isConfirmedRelease || mutation.onlyLacksRatesOfOtherCurrencies(run) else {
            throw DomainValidationError.invalidState("incomplete funding backing")
        }
        let newUses = Set(mutation.uses.map(\.id))
        guard Set(mutation.consumptionRates.keys).isSubset(of: newUses),
            Set(mutation.consumptionQuantization.keys).isSubset(of: newUses)
        else {
            throw DomainValidationError.invalidValue("funding conversion mutation")
        }
        if mutation.allocations.isEmpty && mutation.uses.isEmpty && mutation.reassignments.isEmpty { return run.read }
        try FundingAcceptanceValidation.activeTargets(run: run, mutation: mutation)
        try FundingAcceptanceValidation.protectedReserves(run: run, mutation: mutation)
        try FundingAcceptanceValidation.effectiveActuals(run: run, mutation: mutation)
        var records = run.read.records
        records.allocations += mutation.allocations
        records.uses += mutation.uses
        records.reassignments += mutation.reassignments
        for (id, basis) in mutation.consumptionRates { records.consumptionRates[id] = basis }
        for (id, policy) in mutation.consumptionQuantization { records.consumptionQuantization[id] = policy }
        let previous = run.read.basis
        let next = try CalculationReadBasis(
            spaceID: previous.spaceID, principal: previous.principal, storeID: previous.storeID,
            storeGeneration: previous.storeGeneration.advanced(), accessRevision: previous.accessRevision)
        let read = try FundingRead(
            basis: next, cutoff: run.read.cutoff, reportingCurrency: run.read.reportingCurrency, records: records)
        let candidate = try evaluate(read: read, currentReadBasis: next)
        try FundingAcceptanceValidation.countedConsumption(candidate: candidate, mutation: mutation)
        let releaseWithoutNewGaps = mutation.isConfirmedRelease && candidate.gaps.isSubset(of: run.gaps)
        let assignmentWithoutNewGaps =
            mutation.onlyLacksRatesOfOtherCurrencies(candidate) && candidate.gaps.isSubset(of: run.gaps)
        guard candidate.isComplete || releaseWithoutNewGaps || assignmentWithoutNewGaps else {
            throw DomainValidationError.invalidState("incomplete funding backing")
        }
        guard try FundingAcceptanceValidation.backing(before: run, after: candidate, mutation: mutation) else {
            throw DomainValidationError.outOfRange("funding shortage")
        }
        try FundingAcceptanceValidation.reserves(before: run, after: candidate, mutation: mutation)
        return read
    }
}

enum FundingAcceptanceValidation {
    static func backing(before: FundingRun, after: FundingRun, mutation: FundingMutation) throws -> Bool {
        if after.exactShortage.value.isZero { return true }
        guard mutation.allocations.isEmpty, mutation.reassignments.isEmpty,
            try after.exactShortage.value.compared(to: before.exactShortage.value) != .orderedDescending
        else { return false }
        for (reference, capacity) in before.sourceRemaining {
            let next = after.sourceRemaining[reference] ?? .zero
            if try next.compared(to: capacity) == .orderedAscending { return false }
        }
        return true
    }

    static func activeTargets(run: FundingRun, mutation: FundingMutation) throws {
        let records = run.read.records
        var references = mutation.allocations.map(\.target)
        for link in mutation.reassignments {
            let destination =
                (mutation.allocations + records.allocations).first { $0.id == link.destination }
            guard let destination else { throw DomainValidationError.missingReference("reassignment destination") }
            references.append(destination.target)
        }
        for reference in references {
            try reference.require(spaceID: run.read.basis.spaceID)
            guard let target = records.targets.first(where: { $0.id == reference.id }) else {
                throw DomainValidationError.missingReference("funding target")
            }
            guard target.metadata.state.isActive else {
                throw DomainValidationError.invalidState("inactive funding target")
            }
        }
    }

    static func protectedReserves(run: FundingRun, mutation: FundingMutation) throws {
        let protectedTargets = Set(
            run.read.records.targets.filter { $0.definition.purpose == .protectedReserve }.map(\.id))
        for allocation in mutation.allocations
        where protectedTargets.contains(allocation.target.id) && !allocation.assignment.protected {
            throw DomainValidationError.invalidState("protected reserve allocation must be protected")
        }
    }

    static func effectiveActuals(run: FundingRun, mutation: FundingMutation) throws {
        let effective = Set(
            run.read.records.events.filter { $0.metadata.state.hasFinancialEffect }
                .flatMap { $0.components.map(\.id) })
        for use in mutation.uses {
            if case .consumed(let reference) = use.kind, !effective.contains(reference.id) {
                throw DomainValidationError.missingReference("funding consumption actual")
            }
        }
    }

    static func countedConsumption(candidate: FundingRun, mutation: FundingMutation) throws {
        for use in mutation.uses {
            if case .consumed(let reference) = use.kind, candidate.inactiveConsumption.contains(reference) {
                throw DomainValidationError.outOfRange("funding actual consumption")
            }
        }
    }

    static func reserves(before: FundingRun, after: FundingRun, mutation: FundingMutation) throws {
        for reference in mutation.confirmedReserveReductions {
            try reference.require(spaceID: before.read.basis.spaceID)
            guard before.read.records.targets.contains(where: { $0.id == reference.id }) else {
                throw DomainValidationError.missingReference("confirmed reserve target")
            }
        }
        for target in after.read.records.targets {
            guard let minimum = target.definition.minimumReserve else { continue }
            let reference = ScopedReference(spaceID: after.read.basis.spaceID, id: target.id)
            if mutation.confirmedReserveReductions.contains(reference) { continue }
            let earlier = before.read.records.allocations.filter { $0.target == reference }.map(\.id)
            let later = after.read.records.allocations.filter { $0.target == reference }.map(\.id)
            if Set(earlier) == Set(later),
                later.allSatisfy({ before.outstanding[$0] == after.outstanding[$0] })
            {
                continue
            }
            let old = try funded(target: reference, currency: minimum.currency, run: before)
            let next = try funded(target: reference, currency: minimum.currency, run: after)
            let floor = try FundingArithmetic.minimum(old, ExactRational(minimum.amount))
            guard try next.compared(to: floor) != .orderedAscending else {
                throw DomainValidationError.invalidState("minimum reserve release requires confirmation")
            }
        }
    }

    static func funded(
        target: ScopedReference<FundingTarget>, currency: Currency, run: FundingRun
    ) throws -> ExactRational {
        var amount: ExactRational = .zero
        for allocation in run.read.records.allocations where allocation.target == target {
            guard let remaining = run.outstanding[allocation.id] else { continue }
            let context = try FinancialCalculationContext(
                basis: run.read.basis, cutoff: run.read.cutoff,
                reportingCurrency: currency, rates: run.read.records.rates)
            guard let converted = try context.converted(remaining) else {
                throw DomainValidationError.currencyMismatch
            }
            amount = try amount.adding(converted.value)
        }
        return amount
    }
}
