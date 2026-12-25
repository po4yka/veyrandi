public import Foundation

public enum CategoryApplicability: String, Hashable, Sendable {
    case expense, income, both

    public func permits(_ purpose: ComponentPurpose, direction: TransferDirection) -> Bool {
        let side: Self
        switch purpose {
        case .expense, .fee, .refund: side = .expense
        case .income: side = .income
        case .interest: side = direction == .incoming ? .income : .expense
        default: return false
        }
        return self == .both || self == side
    }
}

public enum CategoryIcon: String, Hashable, Sendable, CaseIterable {
    case tag
    case house, key, sofa, washingMachine = "washing-machine", plug, flame, droplets, wifi, lightbulb
    case sprayBottle = "spray-bottle", sprout, hammer
    case shoppingBasket = "shopping-basket", utensils, pizza, coffee, wine, cakeSlice = "cake-slice"
    case car, fuel, squareParking = "square-parking", taxi, wrench, bus, trainFront = "train-front", bike, plane
    case ship, bed, luggage
    case heartPulse = "heart-pulse", pill, stethoscope, tooth, glasses, brain, dumbbell, lotus, scissors
    case lipstick
    case stroller, stackingRings = "stacking-rings", backpack, graduationCap = "graduation-cap"
    case pawPrint = "paw-print", gift, balloon, tulip, handHeart = "hand-heart", candle
    case clapperboard, gamepad2 = "gamepad-2", music, book, palette, camera, ticket, ball, tent
    case shoppingBag = "shopping-bag", shirt, shoe, gem, watch, smartphone, laptop, package, cigarette, dice
    case receiptText = "receipt-text", coins, creditCard = "credit-card", piggyBank = "piggy-bank", percent
    case stamp, scale, siren, umbrella, handshake, idCard = "id-card"
    case briefcase, printer, megaphone, cloud, television = "tv", globe, bot, newspaper, mail
    case refreshCw = "refresh-cw"
}

public enum CategoryColor: String, Hashable, Sendable, CaseIterable {
    case housing, eating, fees, groceries, transport, travel, subscriptions, health

    public static func next(after used: some Sequence<Self>) -> Self {
        var counts = Dictionary(uniqueKeysWithValues: allCases.map { ($0, 0) })
        for color in used { counts[color, default: 0] += 1 }
        return allCases.min { counts[$0, default: 0] < counts[$1, default: 0] } ?? .housing
    }
}

extension LedgerCatalog {
    public var nextCategoryColor: CategoryColor {
        CategoryColor.next(after: categories.filter(\.metadata.state.isActive).map(\.color))
    }
}

public struct Category: Hashable, DomainEntity {
    public static let stableTag = "Category"
    public let id: EntityID<Category>
    public let metadata: RecordMetadata
    public let name: String
    public let parent: ScopedReference<Category>?
    public let applicability: CategoryApplicability
    public let icon: CategoryIcon
    public let color: CategoryColor

    public init(
        id: EntityID<Category> = .init(), metadata: RecordMetadata, name: String,
        parent: ScopedReference<Category>? = nil, applicability: CategoryApplicability = .expense,
        icon: CategoryIcon = .tag, color: CategoryColor
    ) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("category name")
        }
        try parent?.require(spaceID: metadata.spaceID)
        guard parent?.id != id else { throw DomainValidationError.invalidValue("category cycle") }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.parent = parent
        self.applicability = applicability
        self.icon = icon
        self.color = color
    }

    public static func validateHierarchy(_ categories: [Self]) throws {
        guard Set(categories.map(\.id)).count == categories.count else {
            throw DomainValidationError.duplicateIdentity
        }
        let lookup = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
        for category in categories {
            var visited = Set<EntityID<Category>>()
            var current: Category? = category
            while let node = current {
                guard visited.insert(node.id).inserted else {
                    throw DomainValidationError.invalidValue("category cycle")
                }
                if let parent = node.parent {
                    guard let target = lookup[parent.id] else {
                        throw DomainValidationError.missingReference("category parent")
                    }
                    try target.metadata.require(spaceID: node.metadata.spaceID)
                    if node.metadata.state.hasFinancialEffect, !target.metadata.state.hasFinancialEffect {
                        throw DomainValidationError.invalidState("removed category parent")
                    }
                    current = target
                } else {
                    current = nil
                }
            }
        }
    }
}

public struct Tag: Hashable, DomainEntity {
    public static let stableTag = "Tag"
    public let id: EntityID<Tag>
    public let metadata: RecordMetadata
    public let name: String
    public init(id: EntityID<Tag> = .init(), metadata: RecordMetadata, name: String) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("tag name")
        }
        self.id = id
        self.metadata = metadata
        self.name = name
    }
}

public enum CounterpartyRole: String, Hashable, Sendable, CaseIterable { case merchant, recipient, person }

public struct Counterparty: Hashable, DomainEntity {
    public static let stableTag = "Counterparty"
    public let id: EntityID<Counterparty>
    public let metadata: RecordMetadata
    public let name: String
    public let roles: Set<CounterpartyRole>
    public init(
        id: EntityID<Counterparty> = .init(), metadata: RecordMetadata,
        name: String, roles: Set<CounterpartyRole> = []
    ) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("counterparty name")
        }
        self.id = id
        self.metadata = metadata
        self.name = name
        self.roles = roles
    }
}

public struct CounterpartyAlias: Hashable, Sendable {
    public let counterparty: ScopedReference<Counterparty>
    public let name: String
    public let reviewedAt: Date
    public init(counterparty: ScopedReference<Counterparty>, name: String, reviewedAt: Date) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("counterparty alias")
        }
        guard reviewedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("review time")
        }
        self.counterparty = counterparty
        self.name = name
        self.reviewedAt = reviewedAt
    }
}

public struct ClassificationSplit: Hashable, DomainEntity {
    public static let stableTag = "ClassificationSplit"
    public let id: EntityID<ClassificationSplit>
    public let metadata: RecordMetadata
    public let component: ScopedReference<EventComponent>
    public let amount: Money
    public let category: ScopedReference<Category>?
    public let note: String?

    public init(
        id: EntityID<ClassificationSplit> = .init(), metadata: RecordMetadata,
        component: ScopedReference<EventComponent>, amount: Money, category: ScopedReference<Category>? = nil,
        note: String? = nil
    ) throws {
        try component.require(spaceID: metadata.spaceID)
        try category?.require(spaceID: metadata.spaceID)
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        self.id = id
        self.metadata = metadata
        self.component = component
        self.amount = amount
        self.category = category
        self.note = note
    }

    public static func validateTotal(_ splits: [Self], component: EventComponent) throws {
        var total = Money(.zero, currency: component.amount.currency)
        for split in splits {
            try split.metadata.require(spaceID: component.metadata.spaceID)
            guard split.component.id == component.id else {
                throw DomainValidationError.missingReference("classification component")
            }
            total = try total.adding(split.amount)
        }
        guard total == component.amount else { throw DomainValidationError.invalidValue("classification total") }
    }
}

public enum ClassificationTarget: Hashable, Sendable {
    case event(ScopedReference<LedgerEvent>)
    case component(ScopedReference<EventComponent>)
    case split(ScopedReference<ClassificationSplit>)
    public var spaceID: SpaceID {
        switch self {
        case .event(let reference): reference.spaceID
        case .component(let reference): reference.spaceID
        case .split(let reference): reference.spaceID
        }
    }
}

public struct TagLink: Hashable, Sendable {
    public let target: ClassificationTarget
    public let tag: ScopedReference<Tag>
    public init(target: ClassificationTarget, tag: ScopedReference<Tag>) throws {
        try tag.require(spaceID: target.spaceID)
        self.target = target
        self.tag = tag
    }

    public static func validateUnique(_ links: [TagLink], events: [LedgerEvent]) throws {
        guard Set(links).count == links.count else { throw DomainValidationError.invalidValue("duplicate tag link") }
        var parentOfComponent: [EntityID<EventComponent>: ClassificationTarget] = [:]
        var parentOfSplit: [EntityID<ClassificationSplit>: ClassificationTarget] = [:]
        for event in events {
            let space = event.metadata.spaceID
            for component in event.components {
                parentOfComponent[component.id] = .event(.init(spaceID: space, id: event.id))
            }
            for split in event.content.classifications {
                parentOfSplit[split.id] = .component(split.component)
            }
        }
        let linked = Set(links.map { LinkKey(target: $0.target, tag: $0.tag) })
        for link in links {
            var parent = Self.parent(of: link.target, components: parentOfComponent, splits: parentOfSplit)
            while let ancestor = parent {
                if linked.contains(LinkKey(target: ancestor, tag: link.tag)) {
                    throw DomainValidationError.invalidValue("inherited tag link")
                }
                parent = Self.parent(of: ancestor, components: parentOfComponent, splits: parentOfSplit)
            }
        }
    }

    private struct LinkKey: Hashable {
        let target: ClassificationTarget
        let tag: ScopedReference<Tag>
    }

    private static func parent(
        of target: ClassificationTarget, components: [EntityID<EventComponent>: ClassificationTarget],
        splits: [EntityID<ClassificationSplit>: ClassificationTarget]
    ) -> ClassificationTarget? {
        switch target {
        case .event: nil
        case .component(let reference): components[reference.id]
        case .split(let reference): splits[reference.id]
        }
    }
}
