/// What the app does about the What's new sheet at one moment.
public enum NativeWhatsNewDecision: Hashable, Sendable {
    /// Nothing to do.
    case none
    /// Remember the version without a sheet: first launch, or an update with no visible changes.
    case recordSilently
    /// Show the sheet now.
    case show
    /// An update with visible changes waits because an entry, a sheet, or the app lock is in the way.
    case deferred
}

public enum NativeWhatsNewPolicy {
    /// `hasNotes` covers every version after the last seen one up to the current one
    /// (`NativeReleaseNotes.notes(after:through:)`), so a skipped version still shows its notes.
    public static func decide(
        currentVersion: String, lastSeenVersion: String?, hasNotes: Bool, entryOrSheetOpen: Bool, locked: Bool
    ) -> NativeWhatsNewDecision {
        guard let lastSeenVersion else { return .recordSilently }
        guard lastSeenVersion != currentVersion else { return .none }
        guard hasNotes else { return .recordSilently }
        return entryOrSheetOpen || locked ? .deferred : .show
    }
}
