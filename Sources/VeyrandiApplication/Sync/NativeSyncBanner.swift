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
    /// This device has no key for the book. Sync stays stopped until this device joins the book again.
    case keyMissing
    /// The signed-in iCloud account has no copy of a book that was syncing.
    case copyRemoved
    /// The book holds records that its history cannot rebuild, so nothing syncs.
    case cannotSync

    public init?(status: NativeSyncStatus, failure: NativeSyncError?) {
        if failure == .deviceRemoved, !status.enabled { self = .removed; return }
        guard status.enabled else { return nil }
        if !status.conflicts.isEmpty { self = .needsReview(status.conflicts.count); return }
        switch failure {
        case .storageFull: self = .storageFull(waiting: status.waitingCommands)
        case .accountUnavailable: self = .signedOut
        case .keyReplaced: self = .keyReplaced
        // Each of these stops sync until the person acts, so a root screen says so.
        case .missingKey: self = .keyMissing
        case .cloudCopyRemoved: self = .copyRemoved
        case .notRebuildable: self = .cannotSync
        case .transport where status.waitingCommands > 0: self = .offline(waiting: status.waitingCommands)
        default: return nil
        }
    }
}
