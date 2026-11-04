/// Lookup tables built once per evaluation, so each period reads only its own events.
struct BudgetSpendingIndex {
    /// An event that can carry spending, with the components that count as consumption.
    struct Entry {
        let order: Int
        let event: LedgerEvent
        /// The day on the selected date basis, or nil when the event has none.
        let day: FinancialDate?
        let consumed: [EventComponent]
    }

    let accounts: [EntityID<AccountUnit>: ScopedReference<Account>]
    let links: BudgetLinkIndex
    /// True when an effective inclusion rule is restricted by category.
    let restrictsByCategory: Bool
    private let categoryRecords: [EntityID<Category>: Category]
    private let includeDescendants: Bool
    /// Entries with a day on the selected basis up to the cutoff, ordered by day and then by ledger position.
    private let dated: [(day: FinancialDate, entry: Entry)]
    /// Entries with consumption and no day on the selected basis.
    private let undated: [Entry]

    init(_ input: BudgetCalculationInput, cutoff: FinancialDate) throws {
        accounts = Dictionary(uniqueKeysWithValues: input.ledger.units.map { ($0.id, $0.account) })
        links = BudgetLinkIndex(input.selection)
        restrictsByCategory = input.selection.rules.contains {
            $0.metadata.state.hasFinancialEffect && !$0.selection.excluded && !$0.selection.categories.isEmpty
        }
        categoryRecords = Dictionary(uniqueKeysWithValues: input.ledger.catalog.categories.map { ($0.id, $0) })
        includeDescendants = input.selection.includeCategoryDescendants
        var dated: [(day: FinancialDate, entry: Entry)] = []
        var undated: [Entry] = []
        for (order, event) in input.ledger.events.enumerated() where event.metadata.state.hasFinancialEffect {
            guard event.dates.financialDate <= cutoff else { continue }
            let consumed = try event.components.filter { try BudgetEngine.consumption($0, event: event) }
            guard !consumed.isEmpty else { continue }
            let day = event.dates.day(for: input.selection.dateBasis)
            let entry = Entry(order: order, event: event, day: day, consumed: consumed)
            guard let day else {
                undated.append(entry)
                continue
            }
            if day <= cutoff { dated.append((day, entry)) }
        }
        self.dated = dated.sorted {
            $0.day == $1.day ? $0.entry.order < $1.entry.order : $0.day < $1.day
        }
        self.undated = undated
    }

    /// Returns the entries of `range` and every undated entry, in ledger order.
    func entries(in range: FinancialDateRange) -> [Entry] {
        var low = 0
        var high = dated.count
        while low < high {
            let middle = (low + high) / 2
            if dated[middle].day < range.start { low = middle + 1 } else { high = middle }
        }
        var found = undated
        while low < dated.count, dated[low].day <= range.end {
            found.append(dated[low].entry)
            low += 1
        }
        return found.sorted { $0.order < $1.order }
    }

    /// Returns the category and, when descendants count, its ancestors, which are the categories a rule can name.
    func categories(_ category: ScopedReference<Category>?) -> Set<ScopedReference<Category>> {
        guard let category else { return [] }
        guard includeDescendants else { return [category] }
        return BudgetEngine.lineage(of: category, records: categoryRecords)
    }
}

extension BudgetEngine {
    /// The category and its ancestors in `records`: the categories whose selection includes the category when
    /// descendants count (F-035). A parent cycle stops at the first category seen again.
    public static func lineage(
        of category: ScopedReference<Category>, records: [EntityID<Category>: Category]
    ) -> Set<ScopedReference<Category>> {
        var selected: Set<ScopedReference<Category>> = [category]
        var current = records[category.id]
        while let parent = current?.parent, selected.insert(parent).inserted {
            current = records[parent.id]
        }
        return selected
    }
}

/// Tag and context links of one evaluation, indexed by target.
struct BudgetLinkIndex {
    private let tagsByTarget: [ClassificationTarget: Set<ScopedReference<Tag>>]
    private let contextsByEvent:
        [EntityID<LedgerEvent>: (full: Set<ScopedReference<Context>>, shared: Set<ScopedReference<Context>>)]

    init(_ selection: BudgetCalculationSelection) {
        tagsByTarget = Dictionary(grouping: selection.tagLinks, by: \.target).mapValues { Set($0.map(\.tag)) }
        var contexts:
            [EntityID<LedgerEvent>: (full: Set<ScopedReference<Context>>, shared: Set<ScopedReference<Context>>)] = [:]
        for link in selection.contextLinks where link.metadata.state.hasFinancialEffect {
            guard case .event(let reference) = link.target else { continue }
            var entry = contexts[reference.id] ?? ([], [])
            if link.attribution == .fullReference {
                entry.full.insert(link.context)
            } else {
                entry.shared.insert(link.context)
            }
            contexts[reference.id] = entry
        }
        contextsByEvent = contexts
    }

    func targets(event: LedgerEvent, component: EventComponent) -> Set<ClassificationTarget> {
        let space = event.metadata.spaceID
        return [.event(.init(spaceID: space, id: event.id)), .component(.init(spaceID: space, id: component.id))]
    }

    func tags(_ targets: Set<ClassificationTarget>) -> Set<ScopedReference<Tag>> {
        targets.reduce(into: []) { $0.formUnion(tagsByTarget[$1] ?? []) }
    }

    func contexts(event: LedgerEvent) -> (full: Set<ScopedReference<Context>>, shared: Set<ScopedReference<Context>>) {
        let entry = contextsByEvent[event.id] ?? ([], [])
        return (entry.full, entry.shared.subtracting(entry.full))
    }
}
