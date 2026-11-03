import Foundation
import VeyrandiApplication

/// The rules that decide when a shader effect plays, and the constants of the effects (DESIGN.md section 10).
/// The rules are pure, so a host test checks them without a render.
enum NativeShaderPlan {
    /// The frost reveal clears over the short duration.
    static let frostDuration = Motion.seconds(Motion.short)
    /// The system blur radius of the page frost at its start. The frost shader averages taps at 3 and 6 pt; a
    /// Gaussian of about 3.2 pt spreads as far.
    static let pageFrostRadius: Double = 3.2
    /// The ink bleed grows over the medium duration.
    static let inkDuration = Motion.seconds(Motion.medium)
    /// The lens diameter is 36 pt.
    static let lensRadius: Double = 18
    /// The lens magnifies by 1.35.
    static let lensScale: Double = 1.35
    /// The scan sweep crosses the document in 1.2 s.
    static let sweepPeriod: Double = 1.2
    /// The band opacity in the label color.
    static let sweepOpacity: Double = 0.12
    /// With Reduce Motion the band stands at 40 % of the height.
    static let sweepStillPhase: Double = 0.4

    /// The frost plays when amounts change from hidden to shown. Hiding is immediate and plays nothing.
    static func playsFrost(wasHidden: Bool, isHidden: Bool) -> Bool {
        wasHidden && !isHidden
    }

    /// The frost plays when the app lock lifts: the page was locked and is not locked now.
    static func playsUnlockFrost(wasLocked: Bool, isLocked: Bool) -> Bool {
        wasLocked && !isLocked
    }

    /// The ink bleed plays once when a bar that was within its limit is over it. A first view has no earlier
    /// status and plays nothing. Every other change shows the static bar.
    static func playsInkBleed(
        from previous: NativeBudgetBarShares.Status?, to current: NativeBudgetBarShares.Status
    ) -> Bool {
        previous == .within && current == .over
    }

    /// The largest distance that the lens moves a sample: radius x (1 - 1 / scale).
    static func lensSampleOffset(radius: Double = lensRadius, scale: Double = lensScale) -> Double {
        radius * (1 - 1 / scale)
    }

    /// The position of the sweep band from 0 (above the document) to 1 (below it) after `elapsed` seconds.
    /// Reduce Motion gives the still position.
    static func sweepPhase(elapsed: Double, reduceMotion: Bool) -> Double {
        guard !reduceMotion else { return sweepStillPhase }
        let wrapped = elapsed.truncatingRemainder(dividingBy: sweepPeriod)
        return (wrapped < 0 ? wrapped + sweepPeriod : wrapped) / sweepPeriod
    }

    /// The share of a timed run that has passed, from 0 to 1. A run that has not started counts as finished.
    static func fraction(elapsed: Double?, duration: Double) -> Double {
        guard let elapsed, duration > 0 else { return 1 }
        return min(1, max(0, elapsed / duration))
    }
}
