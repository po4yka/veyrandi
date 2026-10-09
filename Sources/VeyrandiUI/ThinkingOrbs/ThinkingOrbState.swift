/// A visual pattern. The owning workflow supplies its actual status separately.
public enum ThinkingOrbState: String, CaseIterable, Sendable {
    case working, searching, solving, listening, connecting, weaving, composing, breathing, shaping
}

/// Separate particle profiles for inline status and larger previews.
public enum ThinkingOrbSize: CaseIterable, Sendable {
    case inline, regular

    public var points: Double { self == .inline ? 20 : 64 }
}
