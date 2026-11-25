import Foundation

struct PlanCostQuote {
    let range: EstimateRange
    let expired: Bool
}

extension PlanCostEngine {
    private static let unixEpochDayIndex = 719_162
    private static let secondsPerDay = 86_400

    static func utcDayStart(_ day: FinancialDate) -> Date {
        Date(timeIntervalSince1970: TimeInterval((GregorianDay.index(day) - unixEpochDayIndex) * secondsPerDay))
    }

    static func validateRevisions(_ input: PlanCostInput, spaceID: SpaceID) throws {
        try PlanningValidation.unique(input.revisions.map(\.id))
        let components = Dictionary(uniqueKeysWithValues: input.components.map { ($0.id, $0) })
        for revision in input.revisions {
            try revision.metadata.require(spaceID: spaceID)
            guard let component = components[revision.component.id] else {
                throw DomainValidationError.missingReference("estimate revision component")
            }
            if revision.metadata.state.hasFinancialEffect, component.definition.pricing.unitPrice != nil {
                throw DomainValidationError.invalidValue("estimate revision unit price")
            }
        }
    }

    static func quotes(_ input: PlanCostInput, cutoff: FinancialDate) -> [EntityID<CostComponent>: PlanCostQuote] {
        let start = utcDayStart(cutoff)
        let end = start.addingTimeInterval(TimeInterval(secondsPerDay))
        let current = input.revisions.filter { $0.metadata.state.hasFinancialEffect && $0.basis.observedAt < end }
        var quotes: [EntityID<CostComponent>: PlanCostQuote] = [:]
        for (component, revisions) in Dictionary(grouping: current, by: { $0.component.id }) {
            guard let effective = revisions.max(by: isEarlier) else { continue }
            quotes[component] = PlanCostQuote(
                range: effective.range, expired: effective.basis.expiresAt.map { $0 < start } ?? false)
        }
        return quotes
    }

    private static func isEarlier(_ left: EstimateRevision, _ right: EstimateRevision) -> Bool {
        if left.basis.observedAt != right.basis.observedAt { return left.basis.observedAt < right.basis.observedAt }
        if left.metadata.revision != right.metadata.revision { return left.metadata.revision < right.metadata.revision }
        return left.id.rawValue.uuidString > right.id.rawValue.uuidString
    }

    static func capture(_ revision: EstimateRevision) -> CalculationInputRevision {
        var values: [CalculationInputValue] = [
            .label(name: "observedAt", value: String(revision.basis.observedAt.timeIntervalSince1970)),
            .label(name: "source", value: revision.basis.source),
        ]
        if let expiresAt = revision.basis.expiresAt {
            values.append(.label(name: "expiresAt", value: String(expiresAt.timeIntervalSince1970)))
        }
        if let low = revision.range.low { values.append(.money(name: "low", value: low)) }
        if let target = revision.range.target { values.append(.money(name: "target", value: target)) }
        if let high = revision.range.high { values.append(.money(name: "high", value: high)) }
        return FinancialInputCapture.record(revision.id, metadata: revision.metadata, values: values)
    }
}
