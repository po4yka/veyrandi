import VeyrandiCore

/// Maps category and group cells. A category is `Group:Category` in one cell, or a Category cell with a Group
/// column. An existing category is used as it is; a group applies to new categories only. A group is a parent
/// category: an existing one by name, or a new one that the commit creates.
struct NativeImportCatalogPlanner {
    struct Entry {
        let group: String?
        let name: String
    }

    let book: LedgerBook
    let entries: [Entry?]
    let categories: [String: VeyrandiCore.Category]

    init(book: LedgerBook, settings: NativeImportSettings, sheet: NativeBankFileSheet) {
        self.book = book
        let texts = NativeImportEvaluation.values(sheet, settings.columns[.category])
        let groups = NativeImportEvaluation.values(sheet, settings.columns[.group])
        entries = zip(texts, groups).map { text, groupText in
            guard let parsed = NativeImportValues.category(text) else { return nil }
            let group = NativeImportValues.name(groupText) ?? parsed.group
            let sameName = group.map { NativeImportValues.key($0) == NativeImportValues.key(parsed.name) } ?? false
            return Entry(group: sameName ? nil : group, name: parsed.name)
        }
        var lookup: [String: VeyrandiCore.Category] = [:]
        for category in book.catalog.categories where category.metadata.state.hasFinancialEffect {
            let key = NativeImportValues.key(category.name)
            if lookup[key] == nil || category.metadata.state.isActive { lookup[key] = category }
        }
        categories = lookup
    }

    func resolve(_ index: Int, income: Bool) -> (ref: NativeImportCategoryRef?, failed: Bool) {
        guard entries.indices.contains(index), let entry = entries[index] else { return (nil, false) }
        let key = NativeImportValues.key(entry.name)
        if let existing = categories[key] {
            let purpose: ComponentPurpose = income ? .income : .expense
            guard existing.metadata.state.isActive,
                existing.applicability.permits(purpose, direction: income ? .incoming : .outgoing)
            else { return (nil, true) }
            return (.existing(.init(spaceID: book.spaceID, id: existing.id)), false)
        }
        let parent = entry.group.flatMap { categories[NativeImportValues.key($0)] }
        return (.planned(key), parent.map { !$0.metadata.state.isActive } ?? false)
    }

    func plans(_ rows: [NativeImportRow]) -> [NativeImportCategoryPlan] {
        var order: [String] = []
        var directions: [String: Set<Bool>] = [:]
        var first: [String: Entry] = [:]
        var groups: [String: [String]] = [:]
        // Ready rows come first, so a failed or excluded row never decides the name or the group.
        let ordered =
            rows.indices.filter { rows[$0].state == .ready } + rows.indices.filter { rows[$0].state != .ready }
        for index in ordered {
            guard case .planned(let key) = rows[index].category, let entry = entries[index] else { continue }
            if first[key] == nil { order.append(key); first[key] = entry }
            guard rows[index].state == .ready else { continue }
            directions[key, default: []].insert(rows[index].isIncome)
            if let group = entry.group, !groups[key, default: []].contains(where: { Self.same($0, group) }) {
                groups[key, default: []].append(group)
            }
        }
        return order.compactMap { key in
            guard let entry = first[key] else { return nil }
            let sides = directions[key] ?? []
            let applicability: CategoryApplicability =
                sides.count > 1 ? .both : (sides.contains(true) ? .income : .expense)
            let parent = entry.group.flatMap { categories[NativeImportValues.key($0)] }
            return .init(
                key: key, name: entry.name, group: entry.group,
                existingGroup: parent.map { .init(spaceID: book.spaceID, id: $0.id) }, applicability: applicability,
                otherGroups: (groups[key] ?? []).filter { other in entry.group.map { !Self.same($0, other) } ?? true })
        }
    }

    private static func same(_ first: String, _ second: String) -> Bool {
        NativeImportValues.key(first) == NativeImportValues.key(second)
    }

    static func newGroups(_ plans: [NativeImportCategoryPlan]) -> [String] {
        var seen: Set<String> = []
        return plans.compactMap { plan in
            guard plan.existingGroup == nil, let group = plan.group,
                seen.insert(NativeImportValues.key(group)).inserted
            else { return nil }
            return group
        }
    }

    /// Existing categories that a row named under another group; their group does not change.
    func keptCategories(_ rows: [NativeImportRow]) -> [String] {
        var names: [String] = []
        for (index, row) in rows.enumerated() {
            guard case .existing(let ref) = row.category, let group = entries[index]?.group,
                let category = book.catalog.categories.first(where: { $0.id == ref.id }),
                !names.contains(category.name)
            else { continue }
            let parent = category.parent.flatMap { parent in book.catalog.categories.first { $0.id == parent.id } }
            if parent.map({ NativeImportValues.key($0.name) }) != NativeImportValues.key(group) {
                names.append(category.name)
            }
        }
        return names
    }
}
