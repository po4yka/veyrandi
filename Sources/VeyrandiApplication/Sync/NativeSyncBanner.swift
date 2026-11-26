public enum NativeSyncBanner: Hashable, Sendable {
    case needsReview(Int)
    case offline(waiting: Int)
    case storageFull(waiting: Int)
    case signedOut
    case removed
    case keyReplaced
    case keyMissing
    case cloudKeyUnavailable
    case copyRemoved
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
        case .missingKey: return .keyMissing
        case .cloudRecoveryKeyUnavailable: return .cloudKeyUnavailable
        case .cloudCopyRemoved: return .copyRemoved
        case .relatedConflict: return .needsReview(1)
        case .notRebuildable, .operationConflict: return .cannotSync
        case .transport where waiting > 0: return .offline(waiting: waiting)
        default: return nil
        }
    }
}
