public enum NativeLocationAccess: Hashable, Sendable {
    case notAsked, allowed, denied

    public var showsPosition: Bool { self == .allowed }
    public var showsOffNote: Bool { self == .denied }
}
