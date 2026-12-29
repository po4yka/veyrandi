public import VeyrandiCore

public enum NativeEntityIdentity: Hashable, Sendable {
    case category(EntityID<VeyrandiCore.Category>, CategoryIcon, CategoryColor)
    case uncategorized, income, transfer
    case subscription(CategoryColor?, service: NativeServiceBrand? = nil)

    public static func subscription(_ subscription: Subscription, in book: LedgerBook) -> Self {
        .subscription(
            subscriptionCategory(subscription, in: book)?.color,
            service: subscription.profile.service.flatMap(NativeServiceCatalog.brand))
    }

    public static func subscription(_ id: EntityID<Subscription>, in book: LedgerBook?) -> Self {
        guard let book, let plan = book.planning.subscriptions.first(where: { $0.subscription.id == id }) else {
            return .subscription(nil)
        }
        return .subscription(plan.subscription, in: book)
    }

    public static func subscriptionCategory(
        _ subscription: Subscription, in book: LedgerBook
    ) -> VeyrandiCore.Category? {
        guard let id = subscription.profile.category?.id else { return nil }
        return book.catalog.categories.first { $0.id == id && $0.metadata.state.isActive }
    }

    public static func of(_ category: VeyrandiCore.Category) -> Self {
        .category(category.id, category.icon, category.color)
    }

    public static func record(_ event: LedgerEvent, in book: LedgerBook) -> Self {
        if let charge = book.serviceSubscription(chargedBy: event) { return .subscription(charge, in: book) }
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
