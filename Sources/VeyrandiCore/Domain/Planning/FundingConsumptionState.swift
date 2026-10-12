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

    func validate(
        components: [ScopedReference<EventComponent>: (EventComponent, FinancialDate, Bool)], cutoff: FinancialDate
    ) throws -> [FundingActualCoverage] {
        var result: [FundingActualCoverage] = []
        for reference in exact.keys.sorted(by: PlanningValidation.identifierOrder) {
            let subtotal = exact[reference, default: .zero]
            guard let component = components[reference]?.0 else {
                throw DomainValidationError.missingReference("funding actual cap")
            }
            let quantization: QuantizedDecimal?
            if let policy = policies[reference] {
                guard policy.scale == component.amount.currency.minorUnits else {
                    throw DomainValidationError.invalidValue("funding consumption precision")
                }
                quantization = try subtotal.quantized(using: policy)
            } else {
                quantization = nil
            }
            let posted = quantization.map { ExactRational($0.value) } ?? subtotal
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
