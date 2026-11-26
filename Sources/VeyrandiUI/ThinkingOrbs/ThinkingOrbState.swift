public enum ThinkingOrbState: String, CaseIterable, Sendable {
    case working, searching, solving, listening, connecting, weaving, composing, breathing, shaping
}

public enum ThinkingOrbSize: CaseIterable, Sendable {
    case inline, regular

    public var points: Double { self == .inline ? 20 : 64 }
}
