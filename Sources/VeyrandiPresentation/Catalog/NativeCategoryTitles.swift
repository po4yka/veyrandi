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
        case .key: "House key"
        case .sofa: "Sofa"
        case .washingMachine: "Washing machine"
        case .plug: "Electricity"
        case .flame: "Flame"
        case .droplets: "Water"
        case .wifi: "Internet"
        case .lightbulb: "Light bulb"
        case .sprayBottle: "Cleaning"
        case .sprout: "Sprout"
        case .hammer: "Hammer"
        case .shoppingBasket: "Basket"
        case .utensils: "Cutlery"
        case .pizza: "Pizza"
        case .coffee: "Coffee"
        case .wine: "Wine"
        case .cakeSlice: "Cake"
        case .car: "Car"
        case .fuel: "Fuel"
        case .squareParking: "Parking"
        case .taxi: "Taxi"
        case .wrench: "Wrench"
        case .bus: "Bus"
        case .trainFront: "Train"
        case .bike: "Bicycle"
        case .plane: "Plane"
        case .ship: "Ship"
        case .bed: "Bed"
        case .luggage: "Suitcase"
        case .heartPulse: "Health"
        case .pill: "Pill"
        case .stethoscope: "Stethoscope"
        case .tooth: "Tooth"
        case .glasses: "Glasses"
        case .brain: "Brain"
        case .dumbbell: "Dumbbell"
        case .lotus: "Lotus"
        case .scissors: "Scissors"
        case .lipstick: "Lipstick"
        case .stroller: "Stroller"
        case .stackingRings: "Toys"
        case .backpack: "Backpack"
        case .graduationCap: "Education"
        case .pawPrint: "Paw"
        case .gift: "Gift"
        case .balloon: "Balloon"
        case .tulip: "Tulip"
        case .handHeart: "Charity"
        case .candle: "Candle"
        case .clapperboard: "Movies"
        case .gamepad2: "Games"
        case .music: "Music"
        case .book: "Books"
        case .palette: "Palette"
        case .camera: "Camera"
        case .ticket: "Ticket"
        case .ball: "Ball"
        case .tent: "Tent"
        case .shoppingBag: "Shopping bag"
        case .shirt: "T-shirt"
        case .shoe: "Shoes"
        case .gem: "Diamond"
        case .watch: "Watch"
        case .smartphone: "Phone"
        case .laptop: "Laptop"
        case .package: "Package"
        case .cigarette: "Cigarette"
        case .dice: "Dice"
        case .receiptText: "Receipt"
        case .coins: "Coins"
        case .creditCard: "Credit card"
        case .piggyBank: "Piggy bank"
        case .percent: "Percent"
        case .stamp: "Stamp"
        case .scale: "Scales"
        case .siren: "Siren"
        case .umbrella: "Umbrella"
        case .handshake: "Handshake"
        case .idCard: "ID card"
        case .briefcase: "Briefcase"
        case .printer: "Printer"
        case .megaphone: "Megaphone"
        case .cloud: "Cloud"
        case .television: "TV"
        case .globe: "Globe"
        case .bot: "Robot"
        case .newspaper: "Newspaper"
        case .mail: "Letter"
        case .refreshCw: "Renewal"
        }
    }
}

public struct CategoryIconGroup: Identifiable, Sendable {
    public let title: String
    public let icons: [CategoryIcon]
    public var id: String { title }

    public static let all: [Self] = [
        .init(
            title: "Home",
            icons: [
                .house, .key, .sofa, .washingMachine, .plug, .flame, .droplets, .wifi, .lightbulb, .sprayBottle,
                .sprout, .hammer,
            ]),
        .init(
            title: "Food",
            icons: [
                .shoppingBasket, .utensils, .pizza, .coffee, .wine, .cakeSlice,
            ]),
        .init(
            title: "Transport and travel",
            icons: [
                .car, .fuel, .squareParking, .taxi, .wrench, .bus, .trainFront, .bike, .plane, .ship, .bed,
                .luggage,
            ]),
        .init(
            title: "Health and care",
            icons: [
                .heartPulse, .pill, .stethoscope, .tooth, .glasses, .brain, .dumbbell, .lotus, .scissors,
                .lipstick,
            ]),
        .init(
            title: "Family and life",
            icons: [
                .stroller, .stackingRings, .backpack, .graduationCap, .pawPrint, .gift, .balloon, .tulip,
                .handHeart, .candle,
            ]),
        .init(
            title: "Leisure",
            icons: [
                .clapperboard, .gamepad2, .music, .book, .palette, .camera, .ticket, .ball, .tent,
            ]),
        .init(
            title: "Shopping",
            icons: [
                .shoppingBag, .shirt, .shoe, .gem, .watch, .smartphone, .laptop, .package, .cigarette, .dice,
            ]),
        .init(
            title: "Money and documents",
            icons: [
                .receiptText, .coins, .creditCard, .piggyBank, .percent, .stamp, .scale, .siren, .umbrella,
                .handshake, .idCard,
            ]),
        .init(
            title: "Work and digital",
            icons: [
                .briefcase, .printer, .megaphone, .cloud, .television, .globe, .bot, .newspaper, .mail, .refreshCw,
            ]),
    ]
}
