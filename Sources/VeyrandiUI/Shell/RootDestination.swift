public enum RootDestination: String, CaseIterable, Hashable, Codable, Sendable {
    case overview
    case transactions
    case planning
    case capital
    case analytics

    public var titleKey: String {
        switch self {
        case .overview: "Overview"
        case .transactions: "Transactions"
        case .planning: "Planning"
        case .capital: "Capital"
        case .analytics: "Analytics"
        }
    }

    public var symbolName: String {
        switch self {
        case .overview: "square.grid.2x2"
        case .transactions: "list.bullet.rectangle"
        case .planning: "calendar.badge.clock"
        case .capital: "building.columns"
        case .analytics: "chart.bar.xaxis"
        }
    }

    public var accessibilityIdentifier: String { "shell.tab." + rawValue }

    public var contextCommand: ContextCommand {
        switch self {
        case .transactions: .search
        case .analytics: .askAI
        case .overview, .planning, .capital: .amounts
        }
    }
}

enum ContextCommandMark: Equatable {
    case symbol(String)
    case orb

    var symbolName: String? { if case .symbol(let name) = self { name } else { nil } }
}

public enum ContextCommand: Hashable, Sendable {
    case amounts
    case search
    case askAI

    func titleKey(amountsHidden: Bool) -> String {
        switch self {
        case .amounts: amountsHidden ? "Show amounts" : "Hide amounts"
        case .search: "Search"
        case .askAI: "Ask AI"
        }
    }

    func mark(amountsHidden: Bool) -> ContextCommandMark {
        switch self {
        case .amounts: .symbol(amountsHidden ? "eye.slash" : "eye")
        case .search: .symbol("magnifyingglass")
        case .askAI: .orb
        }
    }

    var accessibilityIdentifier: String {
        switch self {
        case .amounts: "shell.toolbar.amounts"
        case .search: "shell.toolbar.search"
        case .askAI: "shell.toolbar.askAI"
        }
    }
}
