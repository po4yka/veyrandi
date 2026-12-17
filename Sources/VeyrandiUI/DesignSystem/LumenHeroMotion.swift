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
            content.visualEffect { view, geometry in
                let edge = geometry.bounds(of: .scrollView(axis: .vertical))?.minY ?? 0
                let progress = edge / max(geometry.size.height, 1)
                let leaving = Motion.phase(progress)
                let fade = Motion.phase(progress, in: 0.12...1)
                let soften = Motion.phase(progress, in: 0.35...1)
                return
                    view
                    .opacity(large ? 1 : 1 - LumenHeroMotion.handOffFade * fade)
                    .scaleEffect(moves ? 1 - LumenHeroMotion.handOffShrink * leaving : 1, anchor: .bottom)
                    .offset(y: moves ? LumenHeroMotion.handOff * leaving : 0)
                    .blur(radius: moves ? LumenHeroMotion.handOffBlur * soften : 0)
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
        func lumenPending(_ waiting: Bool, mask: Bool = true) -> some View {
            self
                .redacted(reason: waiting && mask ? .placeholder : [])
                .disabled(waiting)
                .allowsHitTesting(!waiting)
                .accessibilityHidden(waiting)
        }

        func lumenHeroHandOff() -> some View {
            modifier(LumenHeroHandOff())
        }

        func lumenHeroFigureRoll<Trigger: Equatable & SendableMetatype>(trigger: Trigger) -> some View {
            modifier(LumenHeroFigureRollModifier(trigger: trigger))
        }
    }
#endif
