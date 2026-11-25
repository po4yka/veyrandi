public import SwiftUI

public enum PrivacyCoverPolicy {
    public nonisolated static func isCovered(
        phase: ScenePhase, amountsHidden: Bool, hidesInAppSwitcher: Bool = false
    ) -> Bool {
        phase != .active && (amountsHidden || hidesInAppSwitcher)
    }

    public nonisolated static func removalDuration(reduceMotion: Bool) -> Double {
        reduceMotion ? 0 : Motion.seconds(Motion.short)
    }
}
