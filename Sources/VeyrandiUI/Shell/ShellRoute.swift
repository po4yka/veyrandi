public import Foundation

/// A page that the Analytics stack can show.
public enum AnalyticsRoute: Hashable, Codable, Sendable {
    case askAI
}

/// A page that a destination stack can show. A route holds stable identifiers only, never a copied record.
public enum ShellRoute: Hashable, Codable, Sendable {
    case analytics(AnalyticsRoute)
    case accountUnit(root: RootDestination, spaceID: UUID, unitID: UUID)
    case transactionEvent(root: RootDestination, spaceID: UUID, eventID: UUID)

    /// The destination whose stack holds the route.
    public var destination: RootDestination {
        switch self {
        case .analytics: .analytics
        case let .accountUnit(root, _, _): root
        case let .transactionEvent(root, _, _): root
        }
    }
}
