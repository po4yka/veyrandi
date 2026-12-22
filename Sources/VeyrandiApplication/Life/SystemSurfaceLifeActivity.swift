public import Foundation
public import VeyrandiCore

public struct SystemSurfaceLifeActivityTarget: Hashable, Sendable {
    public enum Kind: String, Hashable, Sendable, Codable {
        case shopping
        case weekend
    }

    public let kind: Kind
    public let id: UUID

    public init(kind: Kind, id: UUID) {
        self.kind = kind
        self.id = id
    }
}

public struct SystemSurfaceLifeActivityContent: Hashable, Sendable, Codable {
    public let kind: SystemSurfaceLifeActivityTarget.Kind
    public let checked: Int
    public let itemCount: Int
    public let dates: FinancialDateRange?
    public let updatedAt: Date

    public init(
        kind: SystemSurfaceLifeActivityTarget.Kind, checked: Int = 0, itemCount: Int = 0,
        dates: FinancialDateRange? = nil, updatedAt: Date
    ) {
        self.kind = kind
        self.checked = checked
        self.itemCount = itemCount
        self.dates = dates
        self.updatedAt = updatedAt
    }
}

public enum SystemSurfaceLifeActivity {
    public static func content(
        _ target: SystemSurfaceLifeActivityTarget, in book: NativeLifeBook, today: FinancialDate, now: Date
    ) -> SystemSurfaceLifeActivityContent? {
        switch target.kind {
        case .shopping:
            guard let list = book.shoppingLists.first(where: { $0.id == target.id }), isOpen(list) else { return nil }
            return .init(
                kind: .shopping, checked: list.items.filter(\.inBasket).count, itemCount: list.items.count,
                updatedAt: now)
        case .weekend:
            guard let window = book.weekendWindows.first(where: { $0.id == target.id }), !window.archived,
                today <= window.dates.end
            else { return nil }
            return .init(kind: .weekend, dates: window.dates, updatedAt: now)
        }
    }

    public static func activeShoppingList(in book: NativeLifeBook) -> NativeShoppingList? {
        book.shoppingLists.filter(isOpen).max { $0.createdAt < $1.createdAt }
    }

    private static func isOpen(_ list: NativeShoppingList) -> Bool {
        !list.archived && list.recordedCheckout == nil
    }
}
