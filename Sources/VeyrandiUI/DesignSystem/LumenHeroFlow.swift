#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    enum LumenHeroSide: Hashable, Sendable {
        case income
        case spending
    }

    struct LumenHeroPart: Equatable {
        let fraction: Double
        let color: Color
    }

    struct LumenHeroCurrent<Refill: Equatable>: View {
        let lit: Int
        let mood: LumenMood
        var pace = 0.0
        var spent: [LumenHeroPart] = []
        var pressed = false
        var wave = true
        var still = false
        let refill: Refill
        @State private var shown = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            KeyframeAnimator(initialValue: 1.0, trigger: refill) { progress in
                let drawn = reduceMotion || still ? 1 : (shown ? progress : 0)
                ZStack {
                    LumenHeroCurrentGlow(
                        lit: Double(lit), progress: drawn, press: pressed ? 1 : 0,
                        time: reduceMotion || still ? 0 : nil,
                        mood: mood, wave: wave)
                    LumenHeroCurrentBody(
                        lit: Double(lit), progress: drawn, pace: pace, mood: mood, spent: spent, wave: wave)
                }
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(0, duration: Motion.seconds(LumenHeroMotion.beat))
                    SpringKeyframe(
                        1, duration: Motion.seconds(LumenHeroMotion.fill),
                        spring: Motion.calmSpring(LumenHeroMotion.fill))
                }
            }
            .animation(reduceMotion ? nil : Motion.settle(LumenHeroMotion.fill), value: lit)
            .animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: pressed)
            .onAppear {
                guard !shown else { return }
                if reduceMotion {
                    shown = true
                } else {
                    withAnimation(Motion.settle(LumenHeroMotion.fill).delay(Motion.seconds(LumenHeroMotion.beat))) {
                        shown = true
                    }
                }
            }
            .accessibilityHidden(true)
        }
    }

    private struct LumenHeroCurrentGlow: View, Animatable {
        var lit: Double
        var progress: Double
        var press: Double
        let time: Double?
        let mood: LumenMood
        var wave = true
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) var line = LumenThreadPaint.line

        var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
            get { .init(lit, .init(progress, press)) }
            set { (lit, progress, press) = (newValue.first, newValue.second.first, newValue.second.second) }
        }

        var body: some View {
            let shape = LumenHeroCurrentShape(lit: lit, progress: progress, time: time, mood: mood, wave: wave)
            let glow = LumenHeroCurrentPaint.glow(mood: mood, color: mood.arc(tint: Lumen.tint(palette))[1])
            let strength = colorScheme == .dark ? 0.8 : 0.3
            let weight = LumenThreadPaint(
                tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased, line: line
            ).glowWeight
            return Canvas { context, size in
                guard size.width > 0, shape.litCount > 0, contrast != .increased else { return }
                var threads = Path()
                for index in 0..<shape.litCount { threads.addPath(shape.thread(index, width: size.width)) }
                let share = 0.7 + 0.3 * Double(shape.litCount) / Double(LumenHeroThreads.count)
                context.opacity = min(strength * share * (1 + 0.4 * press), 1)
                context.addFilter(.blur(radius: LumenThreadPaint.glowBlur))
                context.stroke(
                    threads, with: .linearGradient(glow, startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0)),
                    style: StrokeStyle(lineWidth: weight, lineCap: .round))
            }
            .frame(height: LumenHeroCurrentShape.height)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        }
    }

    private struct LumenHeroCurrentBody: View, Animatable {
        var lit: Double
        var progress: Double
        let pace: Double
        let mood: LumenMood
        let spent: [LumenHeroPart]
        var wave = true
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) var line = LumenThreadPaint.line

        var animatableData: AnimatablePair<Double, Double> {
            get { .init(lit, progress) }
            set { (lit, progress) = (newValue.first, newValue.second) }
        }

        var body: some View {
            let (lit, progress, mood, wave) = (lit, progress, mood, wave)
            let kit = LumenThreadPaint(
                tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased, line: line)
            let still = LumenHeroCurrentShape(lit: lit, progress: progress, time: nil, mood: mood, wave: wave)
            let paint = LumenHeroCurrentPaint(mood: mood, kit: kit, lit: still.litCount, spent: spent)
            return GeometryReader { _ in
                LumenHeroClock(speed: LumenHeroThreads.speed(pace: pace)) { time in
                    let flow = time ?? 0
                    let frame = LumenHeroCurrentFrame(
                        shape: LumenHeroCurrentShape(lit: lit, progress: progress, time: flow, mood: mood, wave: wave),
                        paint: paint, time: flow)
                    Canvas(rendersAsynchronously: true) { @Sendable context, size in
                        frame.draw(in: &context, size: size)
                    }
                    .lumenHeroBand()
                }
            }
            .frame(height: LumenHeroCurrentShape.height)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        }
    }
#endif
