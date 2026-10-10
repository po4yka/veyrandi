import Observation

/// A sheet that the shell can present. At most one is open.
public enum ShellSheet: String, Identifiable, Hashable, Sendable {
    case add
    case settings

    public var id: String { rawValue }
}

/// The in-memory state of the shell: the selected destination, one stack for each destination, the open sheet, and
/// the Hide amounts flag. Nothing here persists.
@MainActor @Observable
public final class ShellState {
    public var selection: RootDestination
    public private(set) var paths: [RootDestination: [ShellRoute]]
    public var sheet: ShellSheet?
    public private(set) var amountsHidden: Bool
    public let space: ShellSpace

    /// Starts on Overview with no stack, no sheet, and amounts shown.
    public init(space: ShellSpace) {
        self.selection = .overview
        self.paths = [:]
        self.sheet = nil
        self.amountsHidden = false
        self.space = space
    }

    /// The stack of one destination.
    public func path(for destination: RootDestination) -> [ShellRoute] {
        paths[destination] ?? []
    }

    /// Replaces the stack of one destination. It keeps only the routes that belong to the destination.
    public func setPath(_ path: [ShellRoute], for destination: RootDestination) {
        paths[destination] = path.filter { $0.destination == destination }
    }

    /// Selects the destination of the route and pushes the route there, unless it is already on top.
    public func open(_ route: ShellRoute) {
        let destination = route.destination
        selection = destination
        let stack = path(for: destination)
        if stack.last != route {
            paths[destination] = stack + [route]
        }
    }

    /// Presents a sheet.
    public func present(_ sheet: ShellSheet) {
        self.sheet = sheet
    }

    /// The one writer of the Hide amounts flag.
    public func setAmountsHidden(_ hidden: Bool) {
        amountsHidden = hidden
    }

    /// Flips the Hide amounts flag.
    public func toggleAmounts() {
        setAmountsHidden(!amountsHidden)
    }
}
