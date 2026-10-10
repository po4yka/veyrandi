/// A root destination of the app shell. The raw value is the lowercase English name.
public enum RootDestination: String, CaseIterable, Hashable, Codable, Sendable {
    case overview
    case transactions
    case planning
    case capital
    case analytics

    /// The English catalog key of the title.
    public var titleKey: String {
        switch self {
        case .overview: "Overview"
        case .transactions: "Transactions"
        case .planning: "Planning"
        case .capital: "Capital"
        case .analytics: "Analytics"
        }
    }

    /// The English catalog key of the title of the empty state of the root.
    var emptyTitleKey: String {
        switch self {
        case .overview: "Overview is not available yet"
        case .transactions: "Transactions are not available yet"
        case .planning: "Planning is not available yet"
        case .capital: "Capital is not available yet"
        case .analytics: "Analytics is not available yet"
        }
    }

    /// The SF Symbol of the destination. The symbols date from iOS 13 and 14, so each exists on iOS 26.0
    /// (`name_availability.plist` of CoreGlyphs, recorded in `design.md`).
    public var symbolName: String {
        switch self {
        case .overview: "square.grid.2x2"
        case .transactions: "list.bullet.rectangle"
        case .planning: "calendar.badge.clock"
        case .capital: "building.columns"
        case .analytics: "chart.bar.xaxis"
        }
    }

    /// The language-independent accessibility identifier of the tab.
    public var accessibilityIdentifier: String { "shell.tab." + rawValue }

    /// The command that the toolbar shows next to the More menu.
    public var contextCommand: ContextCommand {
        switch self {
        case .transactions: .search
        case .analytics: .askAI
        case .overview, .planning, .capital: .amounts
        }
    }
}

/// The context item of a root toolbar.
public enum ContextCommand: Hashable, Sendable {
    case amounts
    case search
    case askAI

    /// The English catalog key of the title. It states the action that the next activation performs.
    func titleKey(amountsHidden: Bool) -> String {
        switch self {
        case .amounts: amountsHidden ? "Show amounts" : "Hide amounts"
        case .search: "Search"
        case .askAI: "Ask AI"
        }
    }

    /// The SF Symbol of the command. It shows the action that the next activation performs.
    func symbolName(amountsHidden: Bool) -> String {
        switch self {
        case .amounts: amountsHidden ? "eye" : "eye.slash"
        case .search: "magnifyingglass"
        case .askAI: "sparkles"
        }
    }

    /// The language-independent accessibility identifier of the toolbar item.
    var accessibilityIdentifier: String {
        switch self {
        case .amounts: "shell.toolbar.amounts"
        case .search: "shell.toolbar.search"
        case .askAI: "shell.toolbar.askAI"
        }
    }
}
