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
        case .lightbulb: "Light bulb"
        case .hammer: "Hammer"
        case .shoppingBasket: "Basket"
        case .utensils: "Cutlery"
        case .coffee: "Coffee"
        case .bus: "Bus"
        case .car: "Car"
        case .plane: "Plane"
        case .refreshCw: "Renewal"
        case .smartphone: "Phone"
        case .clapperboard: "Movies"
        case .shirt: "T-shirt"
        case .scissors: "Scissors"
        case .heartPulse: "Health"
        case .dumbbell: "Dumbbell"
        case .graduationCap: "Education"
        case .stroller: "Stroller"
        case .pawPrint: "Paw"
        case .gift: "Gift"
        case .receiptText: "Receipt"
        case .briefcase: "Briefcase"
        case .umbrella: "Umbrella"
        }
    }
}
