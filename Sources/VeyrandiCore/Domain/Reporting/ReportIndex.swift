/// The request and the lookups that one report calculation uses.
struct ReportScope {
    let read: FinancialReportRead
    let index: ReportIndex
}

/// Lookups that one report calculation builds once, so validation and row selection do not scan
/// the ledger, the links or the catalog for every row.
struct ReportIndex {
    /// The first event with each id, as `first(where:)` finds it.
    let eventsByID: [EntityID<LedgerEvent>: LedgerEvent]
    let componentIDs: Set<EntityID<EventComponent>>
    let splitIDs: Set<EntityID<ClassificationSplit>>
    let accountByUnit: [EntityID<AccountUnit>: ScopedReference<Account>]
    /// Targets that carry a link of a selected tag.
    let taggedTargets: Set<ClassificationTarget>
    /// Effective links of selected contexts, by the event they point at.
    let contextLinksByEvent: [ScopedReference<LedgerEvent>: [ContextLink]]
    /// The selected categories, with their descendants when the selection asks for them.
    let matchingCategories: Set<ScopedReference<Category>>

    init(_ read: FinancialReportRead) {
        let ledger = read.source.ledger
        let selection = read.query.selection
        eventsByID = Dictionary(ledger.events.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        componentIDs = Set(ledger.events.flatMap { $0.components.map(\.id) })
        splitIDs = Set(ledger.events.flatMap { $0.content.classifications.map(\.id) })
        accountByUnit = Dictionary(ledger.units.map { ($0.id, $0.account) }, uniquingKeysWith: { first, _ in first })
        taggedTargets = Set(read.tagLinks.filter { selection.tags.contains($0.tag) }.map(\.target))
        var byEvent: [ScopedReference<LedgerEvent>: [ContextLink]] = [:]
        for link in read.contextLinks
        where link.metadata.state.hasFinancialEffect && selection.contexts.contains(link.context) {
            if case .event(let reference) = link.target { byEvent[reference, default: []].append(link) }
        }
        contextLinksByEvent = byEvent
        matchingCategories = Self.categories(selection: selection, catalog: ledger.catalog.categories)
    }

    private static func categories(
        selection: FinancialReportSelection, catalog: [Category]
    ) -> Set<ScopedReference<Category>> {
        var matching = selection.categories
        guard selection.includeDescendants, !matching.isEmpty else { return matching }
        var children: [ScopedReference<Category>: [ScopedReference<Category>]] = [:]
        for category in catalog {
            guard let parent = category.parent else { continue }
            children[parent, default: []].append(.init(spaceID: category.metadata.spaceID, id: category.id))
        }
        var pending = Array(matching)
        while let node = pending.popLast() {
            for child in children[node] ?? [] where matching.insert(child).inserted { pending.append(child) }
        }
        return matching
    }
}
