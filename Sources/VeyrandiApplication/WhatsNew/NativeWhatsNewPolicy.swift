public enum NativeWhatsNewDecision: Hashable, Sendable {
    case none
    case recordSilently
    case show
    case deferred
}

public enum NativeWhatsNewPolicy {
    public static func decide(
        currentVersion: String, lastSeenVersion: String?, hasNotes: Bool, entryOrSheetOpen: Bool, locked: Bool
    ) -> NativeWhatsNewDecision {
        guard let lastSeenVersion else { return .recordSilently }
        guard lastSeenVersion != currentVersion else { return .none }
        guard hasNotes else { return .recordSilently }
        return entryOrSheetOpen || locked ? .deferred : .show
    }
}
