public import SwiftUI

/// The rules for the privacy cover. The cover view applies the results.
public enum PrivacyCoverPolicy {
    /// True when the scene is not active and amounts are hidden.
    ///
    /// This is not a `switch`: `ScenePhase` is not frozen, so a later phase also covers.
    public nonisolated static func isCovered(phase: ScenePhase, amountsHidden: Bool) -> Bool {
        phase != .active && amountsHidden
    }

    /// The seconds that the cover takes to fade out. Reduce Motion removes it at once.
    public nonisolated static func removalDuration(reduceMotion: Bool) -> Double {
        reduceMotion ? 0 : Motion.seconds(Motion.short)
    }
}
