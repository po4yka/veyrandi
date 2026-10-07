/// Lookups built once per validation, so each link resolves its event, use and sibling links without a scan.
struct CardFundingIndex {
    let components: [EntityID<EventComponent>: ResolvedFinancialComponent]
    let uses: [EntityID<FundingUse>: FundingUse]
    let linksByActual: [ScopedReference<EventComponent>: [CardReserveLink]]
    /// Native amount already consumed directly from funding, which shares the cap of a purchase with its reserve.
    /// A failure stays unthrown until a purchase-side check needs it, so link checks keep their earlier errors.
    let consumedByActual: Result<[ScopedReference<EventComponent>: ExactRational], any Error>

    init(_ read: CardFundingRead) {
        var components: [EntityID<EventComponent>: ResolvedFinancialComponent] = [:]
        for event in read.funding.records.events where event.metadata.state.hasFinancialEffect {
            for component in event.components where components[component.id] == nil {
                components[component.id] = .init(event: event, component: component)
            }
        }
        self.components = components
        uses = Dictionary(read.funding.records.uses.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        linksByActual = Dictionary(
            grouping: read.links.filter { $0.metadata.state.hasFinancialEffect }, by: \.request.actual)
        consumedByActual = Result {
            Dictionary(
                try FundingUseResolution.effective(in: read.funding).coverage.map {
                    ($0.component, $0.exactNative.value)
                },
                uniquingKeysWith: { first, _ in first })
        }
    }
}

enum CardFundingValidation {
    static func validate(_ read: CardFundingRead, index: CardFundingIndex) throws {
        let bindings = read.bindings.filter { $0.metadata.state.hasFinancialEffect }
        let links = read.links.filter { $0.metadata.state.hasFinancialEffect }
        try PlanningValidation.unique(read.bindings.map(\.id))
        try PlanningValidation.unique(bindings.map(\.card))
        try PlanningValidation.unique(bindings.map(\.target))
        try PlanningValidation.unique(read.links.map(\.id))
        try PlanningValidation.unique(links.map(\.use))
        guard read.links.count <= 100000 else { throw DomainValidationError.outOfRange("card links") }
        for binding in bindings {
            _ = try self.binding(.init(spaceID: read.funding.basis.spaceID, id: binding.id), read: read)
        }
        for link in read.links { try link.metadata.require(spaceID: read.funding.basis.spaceID) }
        var checked: [(CardReserveLink, ResolvedFinancialComponent)] = []
        for link in links {
            let binding = try self.binding(link.request.binding, read: read)
            let actual = try actual(link.request, binding: binding, read: read, index: index, enforceCutoff: false)
            checked.append((link, actual))
            guard let use = index.uses[link.use],
                use.metadata.state.hasFinancialEffect, use.allocation == link.request.allocation,
                use.money == link.request.adjustment.amount
            else { throw DomainValidationError.conflict }
            try existingUse(use, request: link.request, binding: binding, read: read)
        }
        // Coverage runs after every link matches its use, so a wrong link reports a conflict before a cap error.
        for (link, actual) in checked {
            try coverage(link.request, actual: actual, read: read, index: index, includeNew: false)
        }
    }

    private static func existingUse(
        _ use: FundingUse, request: CardFundingRequest, binding: CardReserveBinding, read: CardFundingRead
    ) throws {
        guard
            let allocation = read.funding.records.allocations.first(where: {
                $0.id == request.allocation.id && $0.metadata.state.hasFinancialEffect
            })
        else { throw DomainValidationError.conflict }
        let confirmed = request.adjustment.confirmedProtectedRelease
        let expected: FundingUseKind
        switch request.adjustment.action {
        case .purchase:
            guard allocation.target != binding.target, !isRepaymentReserve(allocation.target, read: read) else {
                throw DomainValidationError.conflict
            }
            expected = .reassigned(binding.target, confirmedProtectedRelease: confirmed)
        case .repayment:
            guard allocation.target == binding.target else { throw DomainValidationError.conflict }
            expected = .consumed(request.actual)
        case .refund(let destination), .credit(let destination):
            guard allocation.target == binding.target, destination != binding.target else {
                throw DomainValidationError.conflict
            }
            if let destination {
                expected = .reassigned(destination, confirmedProtectedRelease: confirmed)
            } else {
                expected = .released(confirmedProtectedRelease: confirmed)
            }
        }
        guard use.kind == expected else { throw DomainValidationError.conflict }
    }

    static func isRepaymentReserve(_ target: ScopedReference<FundingTarget>, read: CardFundingRead) -> Bool {
        read.funding.records.targets.contains { $0.id == target.id && $0.definition.purpose == .debtRepayment }
    }

    static func binding(
        _ reference: ScopedReference<CardReserveBinding>, read: CardFundingRead
    ) throws -> CardReserveBinding {
        try reference.require(spaceID: read.funding.basis.spaceID)
        guard
            let binding = read.bindings.first(where: { $0.id == reference.id && $0.metadata.state.hasFinancialEffect }),
            let unit = read.funding.records.units.first(where: { $0.id == binding.card.id }),
            let account = read.funding.records.accounts.first(where: { $0.id == unit.account.id }),
            account.type == .credit, account.metadata.state.hasFinancialEffect,
            unit.metadata.state.hasFinancialEffect,
            read.funding.records.targets.contains(where: {
                $0.id == binding.target.id && $0.definition.purpose == .debtRepayment
                    && $0.metadata.state.hasFinancialEffect
            })
        else { throw DomainValidationError.missingReference("card reserve binding") }
        try binding.metadata.require(spaceID: read.funding.basis.spaceID)
        return binding
    }

    static func actual(
        _ request: CardFundingRequest, binding: CardReserveBinding, read: CardFundingRead, index: CardFundingIndex,
        enforceCutoff: Bool = true
    ) throws -> ResolvedFinancialComponent {
        try request.actual.require(spaceID: read.funding.basis.spaceID)
        try request.allocation.require(spaceID: read.funding.basis.spaceID)
        guard let resolved = index.components[request.actual.id],
            !enforceCutoff || resolved.event.dates.financialDate <= read.funding.cutoff
        else {
            throw DomainValidationError.missingReference("card actual")
        }
        let event = resolved.event
        let component = resolved.component
        let cardMovements = event.movements.filter { $0.component == request.actual && $0.accountUnit == binding.card }
        let valid: Bool
        switch request.adjustment.action {
        case .purchase:
            valid =
                [.expense, .fee, .interest].contains(component.purpose)
                && cardMovements.allSatisfy { $0.amount.isNegative }
        case .repayment:
            try CardPaymentEvidence.validate(
                actual: .init(event: event, component: component), binding: binding, read: read)
            return .init(event: event, component: component)
        case .refund: valid = component.purpose == .refund && cardMovements.allSatisfy { $0.amount.isPositive }
        case .credit: valid = component.purpose == .reconciliation && cardMovements.allSatisfy { $0.amount.isPositive }
        }
        guard !cardMovements.isEmpty, valid else { throw DomainValidationError.invalidValue("card actual direction") }
        return .init(event: event, component: component)
    }

    static func coverage(
        _ request: CardFundingRequest, actual: ResolvedFinancialComponent, read: CardFundingRead,
        index: CardFundingIndex, includeNew: Bool = true
    ) throws {
        var total: ExactRational = .zero
        let requests = (index.linksByActual[request.actual] ?? []).map(\.request) + (includeNew ? [request] : [])
        for candidate in requests {
            let amount = try CardPaymentEvidence.converted(
                candidate.adjustment.amount, to: actual.component.amount.currency,
                event: actual.event, cutoff: read.funding.cutoff, explicit: candidate.adjustment.conversion)
            total = try total.adding(amount.value)
        }
        let binding = try self.binding(request.binding, read: read)
        let movements = actual.movements
        let nativeCurrency = movements.first.map { $0.amount.currency } ?? actual.component.amount.currency
        if case .repayment = request.adjustment.action {
            let posted = try total.quantized(using: .init(scale: actual.component.amount.currency.minorUnits))
            guard posted.value <= actual.component.amount.amount else {
                throw DomainValidationError.outOfRange("card actual reserve coverage")
            }
            return
        }
        let side = movements.filter { $0.accountUnit == binding.card }
        let card = try PlanningValidation.total(side.map(\.amount), currency: nativeCurrency)
        let sameDirection = movements.filter { $0.amount.isNegative == card.isNegative }
        let sideTotal = try PlanningValidation.total(sameDirection.map(\.amount), currency: nativeCurrency)
        var cardReserved: ExactRational = .zero
        for candidate in requests where candidate.binding == request.binding {
            let amount = try CardPaymentEvidence.converted(
                candidate.adjustment.amount, to: actual.component.amount.currency,
                event: actual.event, cutoff: read.funding.cutoff, explicit: candidate.adjustment.conversion)
            cardReserved = try cardReserved.adding(amount.value)
        }
        let portion = try ExactRational(card.amount).divided(by: ExactRational(sideTotal.amount))
        let capacity = try ExactRational(actual.component.amount.amount).multiplied(by: portion)
        let consumed = try index.consumedByActual.get()[request.actual] ?? .zero
        guard try cardReserved.compared(to: capacity) != .orderedDescending,
            try total.adding(consumed).compared(to: ExactRational(actual.component.amount.amount))
                != .orderedDescending
        else {
            throw DomainValidationError.outOfRange("card actual reserve coverage")
        }
    }

    static func context(_ read: CardFundingRead) throws -> FinancialCalculationContext {
        try CardFundingCapture.context(read)
    }
}
