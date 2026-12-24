public import SwiftUI

public enum PrivacyCoverPolicy {
    public nonisolated static func isCovered(
        phase: ScenePhase, amountsHidden: Bool, hidesInAppSwitcher: Bool = false, isConnecting: Bool = false,
        isBookOpen: Bool = true
    ) -> Bool {
        phase != .active && (isBookOpen || !isConnecting) && (amountsHidden || hidesInAppSwitcher)
    }

    public nonisolated static func removalDuration(reduceMotion: Bool) -> Double {
        reduceMotion ? 0 : Motion.seconds(Motion.short)
    }
}
