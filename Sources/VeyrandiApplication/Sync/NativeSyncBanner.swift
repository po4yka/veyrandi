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
        guard let banner = Self.banner(for: failure, waiting: status.waitingCommands) else { return nil }
        self = banner
    }

    private static func banner(for failure: NativeSyncError?, waiting: Int) -> NativeSyncBanner? {
        switch failure {
        case .storageFull: return .storageFull(waiting: waiting)
        case .accountUnavailable: return .signedOut
        case .keyReplaced: return .keyReplaced
        // Each of these stops sync until the person acts, so a root screen says so.
        case .missingKey: return .keyMissing
        case .cloudCopyRemoved: return .copyRemoved
        case .notRebuildable: return .cannotSync
        case .transport where waiting > 0: return .offline(waiting: waiting)
        default: return nil
        }
    }
}
