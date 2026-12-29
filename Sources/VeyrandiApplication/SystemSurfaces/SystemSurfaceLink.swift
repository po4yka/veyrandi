public import Foundation
public import VeyrandiCore

public enum SystemSurfaceLink: Hashable, Sendable {
    case overview(spaceID: UUID, month: FinancialDate? = nil)
    case planning(spaceID: UUID)
    case budget(spaceID: UUID, budgetID: UUID)
    case upcoming(spaceID: UUID)
    case capital(spaceID: UUID)
    case accounts(spaceID: UUID)
    case account(spaceID: UUID, unitID: UUID)
    case goal(spaceID: UUID, goalID: UUID)
    case trip(spaceID: UUID, tripID: UUID)
    case record(spaceID: UUID, eventID: UUID)
    case subscription(spaceID: UUID, subscriptionID: UUID)
    case purchaseWait(spaceID: UUID, waitID: UUID)
    case purchaseReview(spaceID: UUID, eventID: UUID)
    case shoppingList(spaceID: UUID?, listID: UUID?)
    case weekendWindow(spaceID: UUID, windowID: UUID)
    case add(spaceID: UUID?)

    public static let scheme = "veyrandi"

    public var url: URL {
        var components = URLComponents()
        components.scheme = Self.scheme
        components.host = "open"
        let (path, space, item): (String, UUID?, UUID?) =
            switch self {
            case .overview(let space, _): ("overview", space, nil)
            case .planning(let space): ("planning", space, nil)
            case .budget(let space, let id): ("budget", space, id)
            case .upcoming(let space): ("upcoming", space, nil)
            case .capital(let space): ("capital", space, nil)
            case .accounts(let space): ("accounts", space, nil)
            case .account(let space, let id): ("account", space, id)
            case .goal(let space, let id): ("goal", space, id)
            case .trip(let space, let id): ("trip", space, id)
            case .record(let space, let id): ("record", space, id)
            case .subscription(let space, let id): ("subscription", space, id)
            case .purchaseWait(let space, let id): ("wait", space, id)
            case .purchaseReview(let space, let id): ("review", space, id)
            case .shoppingList(let space, let id): ("shopping", space, id)
            case .weekendWindow(let space, let id): ("window", space, id)
            case .add(let space): ("add", space, nil)
            }
        components.path = "/" + path
        components.queryItems =
            [
                space.map { URLQueryItem(name: "space", value: $0.uuidString) },
                item.map { URLQueryItem(name: "id", value: $0.uuidString) },
                periodValue.map { URLQueryItem(name: "period", value: $0) },
            ].compactMap { $0 }
        return components.url ?? URL(fileURLWithPath: "/")
    }

    public init?(url: URL) {  // swiftlint:disable:this cyclomatic_complexity
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
            components.scheme == Self.scheme, components.host == "open", components.user == nil,
            components.port == nil, components.fragment == nil
        else { return nil }
        let items = components.queryItems ?? []
        guard Set(items.map(\.name)).count == items.count,
            items.allSatisfy({ ["space", "id", "period"].contains($0.name) })
        else { return nil }
        let period = items.first { $0.name == "period" }
        guard period == nil || components.path == "/overview" else { return nil }
        var month: FinancialDate?
        if let period {
            guard let value = period.value.flatMap(Self.month) else { return nil }
            month = value
        }
        func value(_ name: String) -> UUID?? {
            guard let item = items.first(where: { $0.name == name }) else { return .some(nil) }
            guard let text = item.value, let id = UUID(uuidString: text) else { return nil }
            return .some(id)
        }
        guard let space = value("space"), let item = value("id") else { return nil }
        let path = components.path
        if path == "/add", item == nil {
            self = .add(spaceID: space)
            return
        }
        if path == "/shopping" {
            self = .shoppingList(spaceID: space, listID: item)
            return
        }
        guard let space else { return nil }
        switch (path, item) {
        case ("/overview", nil): self = .overview(spaceID: space, month: month)
        case ("/planning", nil): self = .planning(spaceID: space)
        case ("/budget", let id?): self = .budget(spaceID: space, budgetID: id)
        case ("/upcoming", nil): self = .upcoming(spaceID: space)
        case ("/capital", nil): self = .capital(spaceID: space)
        case ("/accounts", nil): self = .accounts(spaceID: space)
        case ("/account", let id?): self = .account(spaceID: space, unitID: id)
        case ("/goal", let id?): self = .goal(spaceID: space, goalID: id)
        case ("/trip", let id?): self = .trip(spaceID: space, tripID: id)
        case ("/record", let id?): self = .record(spaceID: space, eventID: id)
        case ("/subscription", let id?): self = .subscription(spaceID: space, subscriptionID: id)
        case ("/wait", let id?): self = .purchaseWait(spaceID: space, waitID: id)
        case ("/review", let id?): self = .purchaseReview(spaceID: space, eventID: id)
        case ("/window", let id?): self = .weekendWindow(spaceID: space, windowID: id)
        default: return nil
        }
    }

    private var periodValue: String? {
        guard case .overview(_, let month?) = self else { return nil }
        return String(format: "%04d-%02d", month.year, month.month)
    }

    private static func month(_ text: String) -> FinancialDate? {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2, parts[0].count == 4, parts[1].count == 2,
            parts.allSatisfy({ $0.allSatisfy(\.isASCII) && $0.allSatisfy(\.isNumber) }),
            let year = Int(parts[0]), let month = Int(parts[1])
        else { return nil }
        return FinancialDate(checkedYear: year, month: month, day: 1)
    }
}

public struct SystemSurfaceSearchName: Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case account, goal }

    public let kind: Kind
    public let name: String
    public let link: SystemSurfaceLink

    public init(kind: Kind, name: String, link: SystemSurfaceLink) {
        self.kind = kind
        self.name = name
        self.link = link
    }
}

public enum SystemSurfaceSearchNames {
    public static func names(of book: LedgerBook, amountsHidden: Bool) -> [SystemSurfaceSearchName] {
        let space = book.spaceID.rawValue
        var accounts: Set<EntityID<Account>> = []
        let units = book.units.compactMap { unit -> SystemSurfaceSearchName? in
            guard unit.metadata.state.isActive, accounts.insert(unit.account.id).inserted,
                let account = book.accounts.first(where: { $0.id == unit.account.id }),
                account.metadata.state.isActive
            else { return nil }
            return .init(
                kind: .account, name: account.name, link: .account(spaceID: space, unitID: unit.id.rawValue))
        }
        let goals = book.planning.goals.compactMap { goal -> SystemSurfaceSearchName? in
            guard goal.metadata.state.isActive,
                let target = book.planning.targets.first(where: { $0.id == goal.target.id })
            else { return nil }
            return .init(kind: .goal, name: target.name, link: .goal(spaceID: space, goalID: goal.id.rawValue))
        }
        return (units + goals).compactMap { item in
            let name = amountsHidden ? String(item.name.map { $0.isNumber ? "•" : $0 }) : item.name
            guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return .init(kind: item.kind, name: name, link: item.link)
        }
    }
}
