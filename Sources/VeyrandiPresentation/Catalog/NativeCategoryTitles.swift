public import VeyrandiCore

extension CategoryColor {
    public var nativeTitle: String {
        switch self {
        case .housing: "Terracotta"
        case .eating: "Ochre"
        case .fees: "Brown"
        case .groceries: "Blue"
        case .transport: "Light blue"
        case .travel: "Indigo"
        case .subscriptions: "Pink"
        case .health: "Teal"
        }
    }
}

extension CategoryIcon {
    public var nativeTitle: String {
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
