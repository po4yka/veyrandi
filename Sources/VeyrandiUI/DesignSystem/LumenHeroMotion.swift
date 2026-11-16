#if os(iOS)
    import SwiftUI

    /// The signature moment of the Overview hero: a month change (docs/design/overview-visual-foundation.md).
    ///
    /// - Beat 1, 0 to 0.12 s: the plate dips to 0.985 and its edge flares, then it settles.
    /// - Beat 2, 0 to 0.47 s: the figure rolls its digits under a short blur.
    /// - Beat 3, 0 to 0.57 s: the split bar empties to its two ends, then fills to the new ratio.
    ///
    /// The screen plays the one selection haptic of the month step; the hero adds none. With Reduce Motion, the plate
    /// does not move, the figure does not blur, and the bar does not refill: the new values replace the old values.
    enum LumenHeroMotion {
        /// The dip of the plate, the rise of the blur, and the drain of the bar.
        static let beat = Motion.fast
        /// The settle of the plate and the fall of the blur.
        static let settle = Motion.medium
        /// The fill of the bar to its new ratio.
        static let fill = Motion.long
        /// The scale of the plate at the bottom of its dip.
        static let dipScale = 0.985
        /// The largest blur radius of the rolling figure.
        static let blur = 5.0
    }

    private struct LumenHeroPlateBeat: Equatable {
        var scale = 1.0
        var glow = 0.0
    }

    /// Beat 1: the plate dips once and its edge flares.
    private struct LumenHeroPlateBeatModifier<Trigger: Equatable>: ViewModifier {
        let trigger: Trigger
        let cornerRadius: CGFloat
        let enabled: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var colorScheme

        func body(content: Content) -> some View {
            // The modifier stays when Reduce Motion changes, so the hero keeps its state; only the values stop.
            let active = enabled && !reduceMotion
            content.keyframeAnimator(initialValue: LumenHeroPlateBeat(), trigger: trigger) { view, beat in
                view
                    .overlay {
                        // The edge flares and fades; a fill over the plate would wash out the figure.
                        if active, beat.glow > 0 {
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [
                                            .white.opacity(beat.glow * (colorScheme == .dark ? 0.5 : 0.95)),
                                            .white.opacity(0),
                                        ],
                                        startPoint: .top, endPoint: .bottom),
                                    lineWidth: 2
                                )
                                .allowsHitTesting(false)
                        }
                    }
                    .scaleEffect(active ? beat.scale : 1)
            } keyframes: { _ in
                KeyframeTrack(\.scale) {
                    CubicKeyframe(LumenHeroMotion.dipScale, duration: Motion.seconds(LumenHeroMotion.beat))
                    SpringKeyframe(
                        1, duration: Motion.seconds(LumenHeroMotion.settle),
                        spring: Motion.calmSpring(LumenHeroMotion.settle))
                }
                KeyframeTrack(\.glow) {
                    CubicKeyframe(1, duration: Motion.seconds(LumenHeroMotion.beat))
                    CubicKeyframe(0, duration: Motion.seconds(LumenHeroMotion.fill))
                }
            }
        }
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
        /// The plate beat of the hero when `trigger` changes. Only a plate (`enabled`) beats; a card does not.
        func lumenHeroPlateBeat<Trigger: Equatable>(
            trigger: Trigger, cornerRadius: CGFloat, enabled: Bool = true
        ) -> some View {
            modifier(LumenHeroPlateBeatModifier(trigger: trigger, cornerRadius: cornerRadius, enabled: enabled))
        }

        /// The blurred digit roll of the hero figure when `trigger` changes.
        func lumenHeroFigureRoll<Trigger: Equatable>(trigger: Trigger) -> some View {
            modifier(LumenHeroFigureRollModifier(trigger: trigger))
        }
    }
#endif
