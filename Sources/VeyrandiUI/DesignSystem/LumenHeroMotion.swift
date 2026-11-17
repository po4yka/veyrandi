#if os(iOS)
    import SwiftUI

    /// The signature moment of the Overview hero: a month change (docs/design/overview-visual-foundation.md).
    ///
    /// - Beat 1, 0 to 0.9 s: the aurora crossfades to the colors of the new month.
    /// - Beat 2, 0 to 0.47 s: the figure rolls its digits under a short blur.
    /// - Beat 3, 0 to 0.57 s: the arc goes dark, then its light sweeps to the new share.
    ///
    /// The screen plays the one selection haptic of the month step; the hero adds none. With Reduce Motion, the
    /// figure does not blur and the arc does not sweep: the new values replace the old values.
    enum LumenHeroMotion {
        /// The rise of the blur and the drain of the arc.
        static let beat = Motion.fast
        /// The fall of the blur.
        static let settle = Motion.medium
        /// The sweep of the arc to its new share.
        static let fill = Motion.long
        /// The largest blur radius of the rolling figure.
        static let blur = 5.0
    }

    /// Beat 2: a short blur over the digit roll, so the change reads as motion and not as a jump.
    private struct LumenHeroFigureRollModifier<Trigger: Equatable>: ViewModifier {
        let trigger: Trigger
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func body(content: Content) -> some View {
            content.keyframeAnimator(initialValue: 0.0, trigger: trigger) { view, radius in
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
        func lumenHeroFigureRoll<Trigger: Equatable>(trigger: Trigger) -> some View {
            modifier(LumenHeroFigureRollModifier(trigger: trigger))
        }
    }
#endif
