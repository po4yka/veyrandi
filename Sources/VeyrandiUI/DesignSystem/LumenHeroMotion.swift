#if os(iOS)
    import SwiftUI

    /// The signature moment of the Overview hero: a month change (docs/design/overview-visual-foundation.md).
    /// The screen keeps the hero of the outgoing month until the new month is calculated, at most for `hold`, so
    /// the hero changes in place:
    ///
    /// - Beat 1, at the tap: one selection haptic; the aurora starts its 0.9 s crossfade when the mood changes.
    /// - Beat 2, 0 to 0.47 s after the new values: the figure rolls its digits under a short blur.
    /// - Beat 3, 0 to 0.57 s after the new values: the current draws back to its leading edge, then its threads
    ///   draw again, the outer thread first. The light lands after the digits.
    ///
    /// The screen plays the one haptic of the month step; the hero adds none. With Reduce Motion, the figure does
    /// not blur and the current does not draw: the new values replace the old values.
    enum LumenHeroMotion {
        /// The rise of the blur and the draw back of the current.
        static let beat = Motion.fast
        /// The fall of the blur.
        static let settle = Motion.medium
        /// The draw of the current to its new threads.
        static let fill = Motion.long
        /// The largest blur radius of the rolling figure.
        static let blur = 5.0
        /// The longest time that the outgoing month stays on screen; a slower calculation shows the loading state.
        static let hold = Duration.milliseconds(300)
        /// The hero falls back by this distance under the first card as it leaves the top of the screen.
        static let handOff = 28.0
    }

    /// Beat 2: a short blur over the digit roll, so the change reads as motion and not as a jump.
    private struct LumenHeroFigureRollModifier<Trigger: Equatable & SendableMetatype>: ViewModifier {
        let trigger: Trigger
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func body(content: Content) -> some View {
            content.keyframeAnimator(initialValue: 0.0, trigger: trigger) { [reduceMotion] view, radius in
                view.blur(radius: reduceMotion ? 0 : radius)
            } keyframes: { _ in
                KeyframeTrack {
                    CubicKeyframe(LumenHeroMotion.blur, duration: Motion.seconds(LumenHeroMotion.beat))
                    CubicKeyframe(0, duration: Motion.seconds(LumenHeroMotion.settle))
                }
            }
        }
    }

    extension View {
        /// The blurred digit roll of the hero figure when `trigger` changes.
        func lumenHeroFigureRoll<Trigger: Equatable & SendableMetatype>(trigger: Trigger) -> some View {
            modifier(LumenHeroFigureRollModifier(trigger: trigger))
        }
    }
#endif
