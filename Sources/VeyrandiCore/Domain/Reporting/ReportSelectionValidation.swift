enum ReportSelectionValidation {
    static func validate(_ read: FinancialReportRead) throws {
        let space = read.source.context.basis.spaceID
        let selection = read.query.selection
        for ref in selection.categories { try ref.require(spaceID: space) }
        for ref in selection.accounts { try ref.require(spaceID: space) }
        for ref in selection.tags { try ref.require(spaceID: space) }
        for ref in selection.counterparties { try ref.require(spaceID: space) }
        for ref in selection.contexts { try ref.require(spaceID: space) }
        guard read.source.ledger.events.count <= 100000, read.tagLinks.count <= 100000,
            read.contextLinks.count <= 100000
        else { throw DomainValidationError.outOfRange("report read") }
        for link in read.tagLinks {
            try link.tag.require(spaceID: space)
            guard link.target.spaceID == space else { throw DomainValidationError.scopeMismatch }
        }
        try PlanningValidation.unique(read.contextLinks.map(\.id))
        for link in read.contextLinks { try link.metadata.require(spaceID: space) }
        try ReportAssociationValidation.validate(read)
        try ContextReportAllocation.validate(read)
    }

    static func matches(
        event: LedgerEvent, component: EventComponent, split: ClassificationSplit?,
        read: FinancialReportRead
    ) throws -> Bool {
        guard categoryMatches(split?.category, read: read) else { return false }
        let space = event.metadata.spaceID
        let selection = read.query.selection
        if !selection.contexts.isEmpty {
            let eventRef = ScopedReference(spaceID: space, id: event.id)
            guard
                read.contextLinks.contains(where: {
                    $0.metadata.state.hasFinancialEffect && $0.target == .event(eventRef)
                        && selection.contexts.contains($0.context)
                })
            else { return false }
        }
        guard !selection.tags.isEmpty else { return true }
        var targets: Set<ClassificationTarget> = [
            .event(.init(spaceID: space, id: event.id)),
            .component(.init(spaceID: space, id: component.id)),
        ]
        if let split { targets.insert(.split(.init(spaceID: space, id: split.id))) }
        return read.tagLinks.contains { targets.contains($0.target) && selection.tags.contains($0.tag) }
    }

    private static func categoryMatches(_ category: ScopedReference<Category>?, read: FinancialReportRead) -> Bool {
        let selection = read.query.selection
        guard !selection.categories.isEmpty else { return true }
        guard var node = category else { return false }
        if selection.categories.contains(node) { return true }
        guard selection.includeDescendants else { return false }
        let lookup = Dictionary(uniqueKeysWithValues: read.source.ledger.catalog.categories.map { ($0.id, $0) })
        while let parent = lookup[node.id]?.parent {
            if selection.categories.contains(parent) { return true }
            node = parent
        }
        return false
    }
}

enum ContextReportAllocation {
    static func validate(_ read: FinancialReportRead) throws {
        let selected = read.query.selection.contexts
        let links = read.contextLinks.filter { $0.metadata.state.hasFinancialEffect && selected.contains($0.context) }
        let grouped = Dictionary(grouping: links) { $0.target }
        for (target, group) in grouped {
            guard case .event(let ref) = target else { continue }
            guard let event = read.source.ledger.events.first(where: { $0.id == ref.id }) else {
                throw DomainValidationError.missingReference("context event")
            }
            let shares = group.compactMap { link -> Money? in
                if case .apportioned(let amount) = link.attribution { return amount }
                return nil
            }
            guard let currency = shares.first?.currency else { continue }
            let available = try PlanningValidation.total(event.components.map(\.amount), currency: currency)
            let total = try PlanningValidation.total(shares, currency: currency)
            guard total.amount <= available.amount else { throw DomainValidationError.outOfRange("context shares") }
        }
    }

    static func factor(event: LedgerEvent, read: FinancialReportRead) throws -> ExactRational {
        let selected = read.query.selection.contexts
        guard !selected.isEmpty else { return .one }
        let ref = ScopedReference(spaceID: event.metadata.spaceID, id: event.id)
        let links = read.contextLinks.filter {
            $0.target == .event(ref) && $0.metadata.state.hasFinancialEffect && selected.contains($0.context)
        }
        if links.contains(where: { $0.attribution == .fullReference }) { return .one }
        let shares = links.compactMap { link -> Money? in
            if case .apportioned(let amount) = link.attribution { return amount }
            return nil
        }
        guard let currency = shares.first?.currency else { return .zero }
        let available = try PlanningValidation.total(event.components.map(\.amount), currency: currency)
        let selectedAmount = try PlanningValidation.total(shares, currency: currency)
        return try ExactRational(selectedAmount.amount).divided(by: ExactRational(available.amount))
    }
}
