#if os(iOS)
    import SwiftUI

    enum LumenHeroMotion {
        static let beat = Motion.fast
        static let settle = Motion.medium
        static let fill = Motion.long
        static let blur = 5.0
        static let hold = Duration.milliseconds(300)
        static let handOff = 28.0
        static let handOffFade = 0.55
        static let handOffShrink = 0.06
        static let handOffBlur = 6.0
    }

    private struct LumenHeroHandOff: ViewModifier {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize

        func body(content: Content) -> some View {
            let large = textSize.isAccessibilitySize
            let moves = !reduceMotion && !large
            content.scrollTransition(.interactive, axis: .vertical) { view, phase in
                let leaving = phase == .topLeading ? -phase.value : 0
                return
                    view
                    .opacity(large ? 1 : 1 - LumenHeroMotion.handOffFade * leaving)
                    .scaleEffect(moves ? 1 - LumenHeroMotion.handOffShrink * leaving : 1, anchor: .bottom)
                    .offset(y: moves ? LumenHeroMotion.handOff * leaving : 0)
                    .blur(radius: moves ? LumenHeroMotion.handOffBlur * leaving : 0)
            }
        }
    }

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
        func lumenHeroHandOff() -> some View {
            modifier(LumenHeroHandOff())
        }

        func lumenHeroFigureRoll<Trigger: Equatable & SendableMetatype>(trigger: Trigger) -> some View {
            modifier(LumenHeroFigureRollModifier(trigger: trigger))
        }
    }
#endif
