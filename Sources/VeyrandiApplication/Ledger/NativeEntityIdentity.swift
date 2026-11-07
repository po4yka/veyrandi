public import VeyrandiCore

/// What the leading mark of a row stands for. A subscription has no category in Core, so it has its own case and
/// never claims one.
public enum NativeEntityIdentity: Hashable, Sendable {
    case category(EntityID<VeyrandiCore.Category>, CategoryIcon, CategoryColor)
    case uncategorized, income, transfer, subscription

    /// The stored icon and color of a category.
    public static func of(_ category: VeyrandiCore.Category) -> Self {
        .category(category.id, category.icon, category.color)
    }

    /// The first split with a known category names a record; a record with several categories shows the first.
    public static func record(_ event: LedgerEvent, in book: LedgerBook) -> Self {
        for split in event.content.classifications {
            if let id = split.category?.id, let category = book.catalog.categories.first(where: { $0.id == id }) {
                return .of(category)
            }
        }
        let purposes = event.content.components.map(\.purpose)
        if purposes.contains(.transferPrincipal) { return .transfer }
        if purposes.contains(.income) { return .income }
        return .uncategorized
    }
}
