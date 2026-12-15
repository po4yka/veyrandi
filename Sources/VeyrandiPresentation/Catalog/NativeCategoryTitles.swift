public import SwiftUI
public import VeyrandiCore

extension CategoryColor {
    public var nativeTitle: LocalizedStringKey {
        switch self {
        case .housing: "Red"
        case .eating: "Yellow"
        case .fees: "Green"
        case .groceries: "Teal"
        case .transport: "Cyan"
        case .travel: "Blue"
        case .subscriptions: "Purple"
        case .health: "Magenta"
        }
    }
}

extension CategoryIcon {
    public var nativeTitle: LocalizedStringKey {
        switch self {
        case .tag: "Tag"
        case .house: "House"
        case .shoppingBasket: "Basket"
        case .utensils: "Cutlery"
        case .bus: "Bus"
        case .calendarSync: "Renewal"
        case .heartPulse: "Health"
        case .receiptText: "Receipt"
        case .plane: "Plane"
        }
    }
}
