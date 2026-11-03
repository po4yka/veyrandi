public import Foundation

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
    public static func decide(
        currentVersion: String, lastSeenVersion: String?, hasNotes: Bool, entryOrSheetOpen: Bool, locked: Bool
    ) -> NativeWhatsNewDecision {
        guard let lastSeenVersion else { return .recordSilently }
        guard lastSeenVersion != currentVersion else { return .none }
        guard hasNotes else { return .recordSilently }
        return entryOrSheetOpen || locked ? .deferred : .show
    }
}

/// The last version whose notes the person saw. The namespace separates isolated test stores.
public struct NativeWhatsNewStore {
    private let defaults: UserDefaults
    private let key: String

    public init(defaults: UserDefaults = .standard, namespace: UUID? = nil) {
        self.defaults = defaults
        key = "native.whatsNew.lastSeenVersion" + (namespace.map { "." + $0.uuidString } ?? "")
    }

    public var lastSeenVersion: String? { defaults.string(forKey: key) }

    public func record(_ version: String) { defaults.set(version, forKey: key) }
}
