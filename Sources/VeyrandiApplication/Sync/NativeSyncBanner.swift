/// The one sync state that a root screen shows, or nil when nothing needs the person. Waiting changes alone are
/// normal work, so they show only with the reason that keeps them waiting.
public enum NativeSyncBanner: Hashable, Sendable {
    case needsReview(Int)
    case offline(waiting: Int)
    case storageFull(waiting: Int)
    case signedOut
    case removed
    /// iCloud holds the book under another key. Sync stays stopped until this device joins the book again.
    case keyReplaced

    public init?(status: NativeSyncStatus, failure: NativeSyncError?) {
        if failure == .deviceRemoved, !status.enabled { self = .removed; return }
        guard status.enabled else { return nil }
        if !status.conflicts.isEmpty { self = .needsReview(status.conflicts.count); return }
        switch failure {
        case .storageFull: self = .storageFull(waiting: status.waitingCommands)
        case .accountUnavailable: self = .signedOut
        case .keyReplaced: self = .keyReplaced
        case .transport where status.waitingCommands > 0: self = .offline(waiting: status.waitingCommands)
        default: return nil
        }
    }
}
