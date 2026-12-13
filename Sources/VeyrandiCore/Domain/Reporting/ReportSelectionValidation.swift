import Foundation

enum ReportSelectionValidation {
    static func validate(_ read: FinancialReportRead) throws -> ReportIndex {
        let space = read.source.context.basis.spaceID
        let selection = read.query.selection
        for ref in selection.categories { try ref.require(spaceID: space) }
        for ref in selection.accounts { try ref.require(spaceID: space) }
        for ref in selection.units { try ref.require(spaceID: space) }
        for ref in selection.tags { try ref.require(spaceID: space) }
        for ref in selection.counterparties { try ref.require(spaceID: space) }
        for ref in selection.contexts { try ref.require(spaceID: space) }
        guard read.source.ledger.eventRows.count <= 100000, read.tagLinks.count <= 100000,
            read.contextLinks.count <= 100000
        else { throw DomainValidationError.outOfRange("report read") }
        for link in read.tagLinks {
            try link.tag.require(spaceID: space)
            guard link.target.spaceID == space else { throw DomainValidationError.scopeMismatch }
        }
        try DomainValidation.unique(read.contextLinks.map(\.id))
        for link in read.contextLinks { try link.metadata.require(spaceID: space) }
        let index = ReportIndex(read)
        try ReportAssociationValidation.validate(read, index: index)
        try ContextReportAllocation.validate(read, index: index)
        return index
    }

    static func matches(
        event: LedgerEvent, component: EventComponent, split: ClassificationSplit?,
        read: FinancialReportRead, index: ReportIndex
    ) throws -> Bool {
        guard categoryMatches(split?.category, read: read, index: index) else { return false }
        let space = event.metadata.spaceID
        let selection = read.query.selection
        if !selection.contexts.isEmpty, index.contextLinksByEvent[.init(spaceID: space, id: event.id)] == nil {
            return false
        }
        guard !selection.tags.isEmpty else { return true }
        var targets: Set<ClassificationTarget> = [
            .event(.init(spaceID: space, id: event.id)),
            .component(.init(spaceID: space, id: component.id)),
        ]
        if let split { targets.insert(.split(.init(spaceID: space, id: split.id))) }
        return !index.taggedTargets.isDisjoint(with: targets)
    }

    private static func categoryMatches(
        _ category: ScopedReference<Category>?, read: FinancialReportRead, index: ReportIndex
    ) -> Bool {
        guard !read.query.selection.categories.isEmpty else { return true }
        guard let category else { return false }
        return index.matchingCategories.contains(category)
    }
}

enum ContextReportAllocation {
    static func validate(_ read: FinancialReportRead, index: ReportIndex) throws {
        let targets = index.contextLinksByEvent.sorted { $0.key.id.rawValue.uuidString < $1.key.id.rawValue.uuidString }
        for (ref, group) in targets {
            guard let event = read.source.ledger.event(id: ref.id) else {
                throw DomainValidationError.missingReference("context event")
            }
            for (currency, shares) in sharesByCurrency(group) {
                let available = try componentsTotal(event, currency: currency)
                let total = try DomainValidation.total(shares, currency: currency)
                guard total.amount <= available.amount else { throw DomainValidationError.outOfRange("context shares") }
            }
        }
    }

    static func factor(
        event: LedgerEvent, component: EventComponent, read: FinancialReportRead, index: ReportIndex
    ) throws -> ExactRational {
        let selected = read.query.selection.contexts
        guard !selected.isEmpty else { return .one }
        let links = index.contextLinksByEvent[.init(spaceID: event.metadata.spaceID, id: event.id)] ?? []
        if links.contains(where: { $0.attribution == .fullReference }) { return .one }
        let currency = component.amount.currency
        guard let shares = sharesByCurrency(links)[currency] else { return .zero }
        let available = try componentsTotal(event, currency: currency)
        let selectedAmount = try DomainValidation.total(shares, currency: currency)
        return try ExactRational(selectedAmount.amount).divided(by: ExactRational(available.amount))
    }

    private static func sharesByCurrency(_ links: [ContextLink]) -> [Currency: [Money]] {
        var shares: [Currency: [Money]] = [:]
        for link in links {
            if case .apportioned(let amount) = link.attribution { shares[amount.currency, default: []].append(amount) }
        }
        return shares
    }

    private static func componentsTotal(_ event: LedgerEvent, currency: Currency) throws -> Money {
        try DomainValidation.total(
            event.components.map(\.amount).filter { $0.currency == currency }, currency: currency)
    }
}
