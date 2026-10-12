import Foundation

struct PlanCostState {
    let context: FinancialCalculationContext
    var components: [EntityID<CostComponent>: ExactEstimateRange] = [:]
    var kinds: [EntityID<CostComponent>: CostKind] = [:]
    var parents: [EntityID<CostComponent>: EntityID<CostComponent>] = [:]
    var excluded: Set<EntityID<CostComponent>> = []
    var horizon: FinancialDateRange?
    var gaps: [String] = []
    var gapKinds: [String: CostKind] = [:]
    mutating func gap(_ text: String, kind: CostKind) {
        gaps.append(text)
        gapKinds[text] = kind
    }
    /// `available` holds the selected costs whose chain of included-in-parent links reaches a selected cost.
    /// A `quote` replaces the estimate range of the cost and adds a gap when it had expired.
    mutating func include(
        _ cost: CostComponent, available: Set<EntityID<CostComponent>>, quote: PlanCostQuote? = nil
    ) throws {
        if cost.definition.pricing.includedInParent {
            guard let parent = cost.definition.parent, available.contains(parent.id) else {
                gap("included cost missing parent \(cost.id.rawValue)", kind: cost.definition.kind)
                return
            }
            excluded.insert(cost.id)
            parents[cost.id] = parent.id
        }
        let pricing = cost.definition.pricing
        let range: ExactEstimateRange
        if let price = pricing.unitPrice {
            let value = try context.converted(price)?.scaled(by: ExactRational(pricing.quantity ?? .one))
            range = ExactEstimateRange(low: value, target: value, high: value)
        } else {
            let estimate = quote?.range ?? pricing.estimate
            range = try ExactEstimateRange(
                low: estimate.low.flatMap { try context.converted($0) },
                target: estimate.target.flatMap { try context.converted($0) },
                high: estimate.high.flatMap { try context.converted($0) })
        }
        if quote?.expired == true { gap("expired estimate \(cost.id.rawValue)", kind: cost.definition.kind) }
        // The price of an included child changes the totals only when it moves a deposit; `result` reports that gap.
        if range.target == nil, !excluded.contains(cost.id) {
            gap("unknown plan cost \(cost.id.rawValue)", kind: cost.definition.kind)
        }
        components[cost.id] = range
        kinds[cost.id] = cost.definition.kind
    }
    mutating func includeTax(
        _ cost: CostComponent, basis: PlanTaxBasis,
        selected: Set<EntityID<CostComponent>>
    ) throws {
        guard cost.definition.kind == .tax, !basis.components.contains(cost.id) else {
            throw DomainValidationError.invalidValue("plan tax references")
        }
        // A trashed, unselected or dropped base component is unavailable: the tax is unknown, never lower.
        // An included child is already part of its parent price, so a base that lists both counts it once.
        let members = basis.components.filter { !isIncludedDescendant($0, ofAny: basis.components) }
        let values = members.map { components[$0] ?? ExactEstimateRange() }
        let rate = ExactRational(basis.rate)
        let range = try total(values)
        components[cost.id] = try ExactEstimateRange(
            low: range.low?.scaled(by: rate),
            target: range.target?.scaled(by: rate), high: range.high?.scaled(by: rate))
        kinds[cost.id] = .tax
        if basis.included { excluded.insert(cost.id) }
        if cost.definition.pricing.includedInParent {
            guard let parent = cost.definition.parent, selected.contains(parent.id) else {
                throw DomainValidationError.missingReference("included tax parent")
            }
            excluded.insert(cost.id)
            parents[cost.id] = parent.id
        }
        if range.target == nil { gap("unknown tax base \(cost.id.rawValue)", kind: .tax) }
    }
    func isIncludedDescendant(_ id: EntityID<CostComponent>, ofAny ancestors: Set<EntityID<CostComponent>>) -> Bool {
        var current = parents[id]
        while let parent = current {
            if ancestors.contains(parent) { return true }
            current = parents[parent]
        }
        return false
    }
    func total(_ ranges: [ExactEstimateRange]) throws -> ExactEstimateRange {
        try ExactEstimateRange(
            low: sum(ranges.map(\.low)), target: sum(ranges.map(\.target)), high: sum(ranges.map(\.high)))
    }
    func sum(_ values: [ExactQuantity?]) throws -> ExactQuantity? {
        guard values.allSatisfy({ $0 != nil }) else { return nil }
        return try values.compactMap { $0 }.reduce(PlanningEngineArithmetic.zero(context.reportingCurrency)) {
            try $0.adding($1)
        }
    }
    mutating func result(
        plan: EntityID<PlannedSpending>, status: PlanStatus, selected: Set<EntityID<PlanVariant>>,
        owners: [EntityID<CostComponent>: EntityID<PlannedSpending>], statuses: [EntityID<PlannedSpending>: PlanStatus]
    ) throws -> PlanCostCalculation {
        let included = components.filter { !excluded.contains($0.key) }
        var consumed = try total(included.filter { kinds[$0.key] != .deposit }.map(\.value))
        var refundable = try total(included.filter { kinds[$0.key] == .deposit }.map(\.value))
        for (child, parent) in parents.sorted(by: { $0.key.rawValue < $1.key.rawValue }) {
            guard let range = components[child], let parentRange = components[parent] else { continue }
            try validateIncluded(range, in: parentRange)
            // Only a child that moves value between a deposit and a non-deposit changes the totals.
            guard (kinds[child] == .deposit) != (kinds[parent] == .deposit) else { continue }
            if range.target == nil { gap("unknown plan cost \(child.rawValue)", kind: kinds[child] ?? .item) }
            if kinds[child] == .deposit {
                consumed = try subtract(consumed, range)
                refundable = try add(refundable, range)
            } else {
                refundable = try subtract(refundable, range)
                consumed = try add(consumed, range)
            }
        }
        try validateRange(consumed)
        try validateRange(refundable)
        let intent = included.filter { owners[$0.key].flatMap { statuses[$0] } != .cancelled }
        return try PlanCostCalculation(
            plan: plan, status: status, plans: statuses, owners: owners, intentCash: total(Array(intent.values)),
            intentComponents: Set(components.keys.filter { owners[$0].flatMap { statuses[$0] } != .cancelled }),
            selected: selected, cash: total(Array(included.values)),
            consumed: consumed, refundable: refundable, components: components, kinds: kinds,
            additive: Set(included.keys), horizon: horizon, gapKinds: gapKinds)
    }
    func add(_ left: ExactEstimateRange, _ right: ExactEstimateRange) throws -> ExactEstimateRange {
        try total([left, right])
    }
    /// Interval subtraction: the lowest result pairs the low bound of `left` with the high bound of `right`.
    func subtract(_ left: ExactEstimateRange, _ right: ExactEstimateRange) throws -> ExactEstimateRange {
        let low = try difference(left.low, right.high)
        return try ExactEstimateRange(
            low: low.map { $0.value.isNegative ? PlanningEngineArithmetic.zero(context.reportingCurrency) : $0 },
            target: difference(left.target, right.target), high: difference(left.high, right.low))
    }
    func validateIncluded(_ child: ExactEstimateRange, in parent: ExactEstimateRange) throws {
        let pairs = [(child.low, parent.low), (child.target, parent.target), (child.high, parent.high)]
        for case (let child?, let parent?) in pairs {
            guard try child.value.compared(to: parent.value) != .orderedDescending else {
                throw DomainValidationError.invalidValue("included cost exceeds parent")
            }
        }
    }
    func difference(_ left: ExactQuantity?, _ right: ExactQuantity?) throws -> ExactQuantity? {
        guard let left, let right else { return nil }
        return try left.subtracting(right)
    }
    func validateRange(_ range: ExactEstimateRange) throws {
        let values = [range.low, range.target, range.high].compactMap { $0 }
        guard values.allSatisfy({ !$0.value.isNegative }) else {
            throw DomainValidationError.invalidValue("included cost exceeds parent")
        }
        for pair in zip(values, values.dropFirst()) {
            guard try pair.0.value.compared(to: pair.1.value) != .orderedDescending else {
                throw DomainValidationError.invalidValue("inconsistent component scenarios")
            }
        }
    }
}
