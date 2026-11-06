/// When-in-use location access. `.restricted` counts as denied. Every state keeps saved places and the list usable.
public enum NativeLocationAccess: Hashable, Sendable {
    case notAsked, allowed, denied

    /// The map shows the position of the person and the location button only when access is allowed.
    public var showsPosition: Bool { self == .allowed }
    /// The summary says that location is off only after a denial. Not asked is not an error.
    public var showsOffNote: Bool { self == .denied }
}
