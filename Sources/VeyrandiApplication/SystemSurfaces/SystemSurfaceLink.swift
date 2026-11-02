public import Foundation

/// A destination that a system surface opens in the host app. The URL holds stable identifiers only.
public enum SystemSurfaceLink: Hashable, Sendable {
    case overview(spaceID: UUID)
    case planning(spaceID: UUID)
    case budget(spaceID: UUID, budgetID: UUID)
    case upcoming(spaceID: UUID)
    case capital(spaceID: UUID)
    case accounts(spaceID: UUID)
    case account(spaceID: UUID, unitID: UUID)
    case trip(spaceID: UUID, tripID: UUID)
    case record(spaceID: UUID, eventID: UUID)
    case subscription(spaceID: UUID, subscriptionID: UUID)
    /// Opens entry in the current space. The space is nil when the surface does not know it.
    case add(spaceID: UUID?)

    public static let scheme = "veyrandi"

    public var url: URL {
        var components = URLComponents()
        components.scheme = Self.scheme
        components.host = "open"
        let (path, space, item): (String, UUID?, UUID?) =
            switch self {
            case .overview(let space): ("overview", space, nil)
            case .planning(let space): ("planning", space, nil)
            case .budget(let space, let id): ("budget", space, id)
            case .upcoming(let space): ("upcoming", space, nil)
            case .capital(let space): ("capital", space, nil)
            case .accounts(let space): ("accounts", space, nil)
            case .account(let space, let id): ("account", space, id)
            case .trip(let space, let id): ("trip", space, id)
            case .record(let space, let id): ("record", space, id)
            case .subscription(let space, let id): ("subscription", space, id)
            case .add(let space): ("add", space, nil)
            }
        components.path = "/" + path
        components.queryItems =
            [
                space.map { URLQueryItem(name: "space", value: $0.uuidString) },
                item.map { URLQueryItem(name: "id", value: $0.uuidString) },
            ].compactMap { $0 }
        return components.url ?? URL(fileURLWithPath: "/")
    }

    /// Reads a link from an untrusted URL. Any unknown path, missing identifier, or extra part gives nil.
    public init?(url: URL) {  // swiftlint:disable:this cyclomatic_complexity
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
            components.scheme == Self.scheme, components.host == "open", components.user == nil,
            components.port == nil, components.fragment == nil
        else { return nil }
        let items = components.queryItems ?? []
        guard Set(items.map(\.name)).count == items.count, items.allSatisfy({ ["space", "id"].contains($0.name) })
        else { return nil }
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
        guard let space else { return nil }
        switch (path, item) {
        case ("/overview", nil): self = .overview(spaceID: space)
        case ("/planning", nil): self = .planning(spaceID: space)
        case ("/budget", let id?): self = .budget(spaceID: space, budgetID: id)
        case ("/upcoming", nil): self = .upcoming(spaceID: space)
        case ("/capital", nil): self = .capital(spaceID: space)
        case ("/accounts", nil): self = .accounts(spaceID: space)
        case ("/account", let id?): self = .account(spaceID: space, unitID: id)
        case ("/trip", let id?): self = .trip(spaceID: space, tripID: id)
        case ("/record", let id?): self = .record(spaceID: space, eventID: id)
        case ("/subscription", let id?): self = .subscription(spaceID: space, subscriptionID: id)
        default: return nil
        }
    }
}
