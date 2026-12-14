public import Foundation

public enum CardFundingEngine {
    public static func accept(
        _ request: CardFundingRequest, read: CardFundingRead,
        currentReadBasis: CalculationReadBasis, at instant: Date
    ) throws -> CardFundingRead {
        guard read.funding.basis == currentReadBasis else { throw DomainValidationError.conflict }
        let index = CardFundingIndex(read)
        try CardFundingValidation.validate(read, index: index)
        let binding = try CardFundingValidation.binding(request.binding, read: read, index: index)
        let actual = try CardFundingValidation.actual(request, binding: binding, read: read, index: index)
        try CardFundingValidation.coverage(request, actual: actual, read: read, index: index)
        let run = try FundingEngine.evaluate(read: read.funding, currentReadBasis: currentReadBasis)
        let prepared = try CardFundingMutation.make(
            request, binding: binding, read: read, index: index, at: instant)
        var mutation = prepared.0
        let use = prepared.1
        if let rate = try CardPaymentEvidence.reserveConversion(request, actual: actual, read: read) {
            mutation.consumptionRates[use.id] = rate
            mutation.consumptionQuantization[use.id] = try .init(scale: actual.component.amount.currency.minorUnits)
        }
        let accepted = try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: currentReadBasis)
        let link = CardReserveLink(
            metadata: try .init(spaceID: currentReadBasis.spaceID, createdAt: instant), request: request, use: use.id)
        return .init(funding: accepted, bindings: read.bindings, links: read.links + [link])
    }

    private static func label(_ gap: FundingGap) -> String {
        switch gap {
        case .balance(let unit): "funding-balance \(unit.id.rawValue.uuidString)"
        case .ineligibleSource(let unit): "funding-ineligible-source \(unit.id.rawValue.uuidString)"
        case .conversion(let pair): "funding-conversion \(pair.source.code)/\(pair.destination.code)"
        }
    }

    public static func summary(
        binding reference: ScopedReference<CardReserveBinding>, read: CardFundingRead,
        currentReadBasis: CalculationReadBasis
    ) throws -> FinancialCalculationResult<CardReserveSummary> {
        guard read.funding.basis == currentReadBasis else { throw DomainValidationError.conflict }
        let index = CardFundingIndex(read)
        try CardFundingValidation.validate(read, index: index)
        let binding = try CardFundingValidation.binding(reference, read: read, index: index)
        let run = try FundingEngine.evaluate(read: read.funding, currentReadBasis: currentReadBasis)
        let context = try CardFundingValidation.context(read)
        var reserve: ExactRational = .zero
        var reserveRateMissing = false
        for allocation in read.funding.records.allocations where allocation.target == binding.target {
            guard let remaining = run.outstanding[allocation.id] else { continue }
            if let converted = try context.converted(remaining) {
                reserve = try reserve.adding(converted.value)
            } else {
                reserveRateMissing = true
            }
        }
        let signed: Money?
        if case .anchored(let balance) = read.funding.records.balances[binding.card] {
            signed = balance
        } else {
            signed = nil
        }
        let debt = signed.map { $0.isNegative ? $0.negated() : Money(.zero, currency: $0.currency) }
        let credit = signed.map { $0.isPositive ? $0 : Money(.zero, currency: $0.currency) }
        let converted = try debt.flatMap {
            $0.isZero ? ExactQuantity(value: .zero, unit: .money(context.reportingCurrency)) : try context.converted($0)
        }
        let unreserved =
            try reserveRateMissing
            ? nil
            : converted.map {
                ExactQuantity(value: FundingArithmetic.positive(try $0.value.subtracting(reserve)), unit: $0.unit)
            }
        var gaps = run.gaps.map(label).sorted()
        if signed == nil { gaps.append("card-balance") }
        if debt != nil && converted == nil { gaps.append("card-debt-rate") }
        if reserveRateMissing { gaps.append("card-reserve-rate") }
        return try .init(
            context: context, formula: "card-reserve",
            value: .init(
                read: read, signedBalance: signed,
                debt: debt, credit: credit, reserve: .init(value: reserve, unit: .money(context.reportingCurrency)),
                unreservedDebt: unreserved, readFundingShortage: run.exactShortage), gaps: gaps)
    }
}

enum CardFundingMutation {
    static func make(
        _ request: CardFundingRequest, binding: CardReserveBinding, read: CardFundingRead, index: CardFundingIndex,
        at instant: Date
    ) throws -> (FundingMutation, FundingUse) {
        guard let source = index.allocations[request.allocation.id] else {
            throw DomainValidationError.missingReference("card source allocation")
        }
        let destination: ScopedReference<FundingTarget>?
        let consume: Bool
        switch request.adjustment.action {
        case .purchase:
            guard source.target != binding.target,
                !CardFundingValidation.isRepaymentReserve(source.target, index: index)
            else {
                throw DomainValidationError.invalidValue("card purchase backing")
            }
            destination = binding.target; consume = false
        case .repayment:
            guard source.target == binding.target else {
                throw DomainValidationError.invalidValue("card repayment reserve")
            }
            destination = nil; consume = true
        case .refund(let target), .credit(let target):
            guard source.target == binding.target, target != binding.target else {
                throw DomainValidationError.invalidValue("card reserve return")
            }
            destination = target; consume = false
        }
        let metadata = try RecordMetadata(spaceID: read.funding.basis.spaceID, createdAt: instant)
        let use = try makeUse(request, destination: destination, consume: consume, metadata: metadata)
        var mutation = FundingMutation()
        mutation.uses = [use]
        mutation.confirmedReserveReductions = request.adjustment.confirmedReserveReductions
        if let destination {
            let assignment = try FundingAssignment(
                money: use.money, source: source.assignment.source,
                protected: source.assignment.protected)
            let allocation = try FundingAllocation(
                metadata: metadata, target: destination,
                assignment: assignment, period: source.period)
            mutation.allocations = [allocation]
            mutation.reassignments = [.init(use: use.id, destination: allocation.id)]
        }
        return (mutation, use)
    }
    private static func makeUse(
        _ request: CardFundingRequest, destination: ScopedReference<FundingTarget>?,
        consume: Bool, metadata: RecordMetadata
    ) throws -> FundingUse {
        let kind: FundingUseKind
        if let destination {
            kind = .reassigned(destination, confirmedProtectedRelease: request.adjustment.confirmedProtectedRelease)
        } else if consume {
            kind = .consumed(request.actual)
        } else {
            kind = .released(confirmedProtectedRelease: request.adjustment.confirmedProtectedRelease)
        }
        return try FundingUse(
            metadata: metadata, allocation: request.allocation, money: request.adjustment.amount, kind: kind)
    }

}
