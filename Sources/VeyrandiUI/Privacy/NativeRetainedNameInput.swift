/// Focus is not permission to show a saved name; only a replacement typed in the active hidden field is visible.
public struct NativeRetainedNameInput {
    private var activeReplacement: String?
    public init() {}
    public func text(_ original: String, hidden: Bool, focused: Bool) -> String {
        guard hidden else { return original }
        return focused && activeReplacement == original ? original : ""
    }
    public mutating func replace(_ value: String, hidden: Bool, focused: Bool) -> String? {
        guard !hidden || focused else { return nil }
        if hidden && activeReplacement == nil && value.isEmpty { return nil }
        activeReplacement = hidden ? value : nil
        return value
    }
    public mutating func reset() { activeReplacement = nil }
}
