import Foundation

struct FundingConsumptionState {
    var exact: [ScopedReference<EventComponent>: ExactRational] = [:]
    var policies: [ScopedReference<EventComponent>: DecimalQuantization] = [:]

    mutating func include(
        reference: ScopedReference<EventComponent>, value: ExactRational,
        policy: DecimalQuantization?
    ) throws {
        exact[reference] = try (exact[reference] ?? .zero).adding(value)
        if let policy {
            if let previous = policies[reference], previous != policy { throw DomainValidationError.conflict }
            policies[reference] = policy
        }
    }

    /// Removes the records whose posted consumption is above their amount and returns them.
    /// A correction can lower a record below its accepted consumption; those uses then do not count.
    mutating func removeExceeded(
        components: [ScopedReference<EventComponent>: (EventComponent, FinancialDate, Bool)]
    ) throws -> Set<ScopedReference<EventComponent>> {
        var exceeded: Set<ScopedReference<EventComponent>> = []
        for reference in exact.keys.sorted(by: PlanningValidation.identifierOrder) {
            guard let component = components[reference]?.0 else { continue }
            let posted = try posted(reference, component: component).posted
            if try posted.compared(to: ExactRational(component.amount.amount)) == .orderedDescending {
                exceeded.insert(reference)
            }
        }
        for reference in exceeded {
            exact[reference] = nil
            policies[reference] = nil
        }
        return exceeded
    }

    private func posted(
        _ reference: ScopedReference<EventComponent>, component: EventComponent
    ) throws -> (quantization: QuantizedDecimal?, posted: ExactRational) {
        let subtotal = exact[reference, default: .zero]
        guard let policy = policies[reference] else { return (nil, subtotal) }
        guard policy.scale == component.amount.currency.minorUnits else {
            throw DomainValidationError.invalidValue("funding consumption precision")
        }
        let quantization = try subtotal.quantized(using: policy)
        return (quantization, ExactRational(quantization.value))
    }

    func validate(
        components: [ScopedReference<EventComponent>: (EventComponent, FinancialDate, Bool)], cutoff: FinancialDate
    ) throws -> [FundingActualCoverage] {
        var result: [FundingActualCoverage] = []
        for reference in exact.keys.sorted(by: PlanningValidation.identifierOrder) {
            let subtotal = exact[reference, default: .zero]
            guard let component = components[reference]?.0 else {
                throw DomainValidationError.missingReference("funding actual cap")
            }
            let (quantization, posted) = try posted(reference, component: component)
            guard try posted.compared(to: ExactRational(component.amount.amount)) != .orderedDescending else {
                throw DomainValidationError.outOfRange("funding actual consumption")
            }
            if let date = components[reference]?.1, date <= cutoff {
                result.append(
                    .init(
                        component: reference,
                        exactNative: .init(value: subtotal, unit: .money(component.amount.currency)),
                        postedNative: .init(value: posted, unit: .money(component.amount.currency)),
                        quantization: quantization,
                        roundingResidual: .init(
                            value: try subtotal.subtracting(posted), unit: .money(component.amount.currency)),
                        limit: component.amount))
            }
        }
        return result.sorted { $0.component.id.rawValue.uuidString < $1.component.id.rawValue.uuidString }
    }
}
